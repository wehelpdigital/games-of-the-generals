package com.godot.game;

import android.animation.TimeAnimator;
import android.content.Context;
import android.graphics.Bitmap;
import android.graphics.BitmapShader;
import android.graphics.Canvas;
import android.graphics.Color;
import android.graphics.LinearGradient;
import android.graphics.Matrix;
import android.graphics.Paint;
import android.graphics.Path;
import android.graphics.PorterDuff;
import android.graphics.RadialGradient;
import android.graphics.RectF;
import android.graphics.Shader;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.os.Handler;
import android.os.Looper;
import android.util.Log;
import android.util.TypedValue;
import android.view.Gravity;
import android.view.View;
import android.view.ViewGroup;
import android.widget.ImageView;
import android.widget.LinearLayout;
import android.widget.TextView;

import androidx.core.content.res.ResourcesCompat;

import org.godotengine.godot.Godot;

/**
 * The Android app's animated loader, the native twin of the web loader (web/shell.src.html) and of
 * the logo's animation in ui/widgets/GameLogo.gd. Godot can only show a still image while it starts,
 * as its thread is busy loading the game. This runs on Android's UI thread, so it keeps moving however
 * long that takes, and it fades out once the game has drawn its first frame.
 *
 * addons/android_loader copies this file into the Gradle build template on every Android export and
 * has GodotApp call show() and engineStarted(). It must never get in the game's way: anything that
 * goes wrong in here takes the loader away and leaves the game to carry on.
 */
final class GameLoader {
	private static final String TAG = "GameLoader";
	/** The engine is inside its first, slow frame by now (the shaders compile there). */
	private static final long FIRST_FRAME_MS = 300;
	/** Lifted anyway this long after the engine started: the render thread may be paused. */
	private static final long FIRST_FRAME_LONGEST_MS = 6000;
	/** Lifted anyway after this long, so the loader can't hide a game that has started. */
	private static final long LONGEST_MS = 90000;

	private static LoaderView current;

	private GameLoader() {
	}

	/** Covers the game's view: from GodotApp.onCreate, after the view is set up. */
	static void show(GodotApp app) {
		try {
			Godot godot = app.getGodot();
			if (godot != null && godot.getRunStatus() == Godot.RunStatus.STARTED) {
				return;  // The activity was recreated around a running game.
			}
			remove();
			LoaderView view = new LoaderView(app);
			app.addContentView(view, new ViewGroup.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT));
			current = view;
			view.start();
			new Handler(Looper.getMainLooper()).postDelayed(GameLoader::finish, LONGEST_MS);
		} catch (Throwable e) {
			Log.w(TAG, "No loader this time", e);
			remove();
		}
	}

	/**
	 * The engine has started and the game's screens are built: from GodotApp.onGodotMainLoopStarted, on
	 * the render thread. A task queued there runs when the frame being drawn is done.
	 */
	static void engineStarted(GodotApp app) {
		Handler main = new Handler(Looper.getMainLooper());
		main.postDelayed(() -> {
			try {
				Godot godot = app.getGodot();
				if (godot == null) {
					finish();
				} else {
					godot.runOnRenderThread(() -> main.post(GameLoader::finish));
				}
			} catch (Throwable e) {
				Log.w(TAG, "Lifting the loader now", e);
				finish();
			}
		}, FIRST_FRAME_MS);
		main.postDelayed(GameLoader::finish, FIRST_FRAME_LONGEST_MS);
	}

	/** Fills the bar and fades out. On the UI thread. */
	private static void finish() {
		LoaderView view = current;
		if (view != null) {
			view.finish();
		}
	}

	private static void remove() {
		LoaderView view = current;
		current = null;
		if (view != null) {
			view.removeNow();
		}
	}

	private static final class LoaderView extends ViewGroup implements TimeAnimator.TimeListener {
		private static final int PAPER = 0xFFFFF8EC;
		private static final int YELLOW = 0xFFFFCF3F;
		private static final int GOLD = 0xFFFFB703;
		private static final int PINK = 0xFFFF4F8B;
		private static final int MINT = 0xFF27C98F;
		private static final int BLUE = 0xFF3D8BFF;
		private static final int NIGHT = 0xFF1D1736;

		private static final float LOGO_WIDTH = 1000f;
		private static final float LOGO_HEIGHT = 740f;
		private static final float INTRO_END = 1.65f;  // When the logo's entrance is over, in seconds.
		private static final float FLOAT_SECONDS = 3.4f;
		private static final float FADE_AFTER = 0.2f;
		private static final float FADE_SECONDS = 0.35f;
		private static final float TIP_SECONDS = 4.5f;
		private static final float TIP_SWAP = 0.35f;
		private static final int MIN_TALL_DP = 520;  // Shorter screens (a phone in landscape) get no tip.

		/** {x, y, width, height} in logo space, as GameLogo.LAYERS. */
		private static final float[] SHIELD = {312, 10, 376, 392};
		private static final float[] STAR = {385, 76, 230, 229};
		private static final float[] WORDMARK = {25, 340, 946, 211};
		private static final float[] RIBBON = {116, 453, 768, 296};
		/** {centre x, centre y, radius, delay}, as GameLogo.SPARKLES. */
		private static final float[][] SPARKLES = {
			{286, 92, 36, 0.2f}, {718, 132, 30, 0.9f}, {690, 42, 20, 1.5f},
			{270, 238, 21, 2.1f}, {918, 292, 25, 1.2f}, {74, 300, 23, 0.6f},
		};
		private static final int[] SPARKLE_COLORS = {MINT, YELLOW, PAPER, PINK, PAPER, YELLOW};
		private static final float SPARKLE_BOX = 80f / 32f;

		/** The web loader's tips. */
		private static final String[] TIPS = {
			"A Spy beats every officer… but a Private takes down a Spy!",
			"Capture the enemy Flag, or march yours to the far row, to win.",
			"Equal ranks clash? Both pieces leave the board.",
			"Your ranks stay hidden until pieces clash. Bluff boldly!",
			"Flag meets Flag? Whoever attacks wins.",
			"A Flag on the last row next to an enemy must survive one more turn.",
			"You field 6 Privates and 2 Spies. Use them wisely.",
			"Practice against the AI for free, no account needed.",
			"Dress up your chips, board and arena in the Shop.",
			"Taunts are free to throw… and free to ignore.",
		};

		private final float dp;
		private final TimeAnimator clock = new TimeAnimator();
		private float time;
		private float finishedAt = -1f;
		private boolean removed;

		private final ImageView shield;
		private final ImageView star;
		private final ImageView wordmark;
		private final ImageView ribbon;
		private final ImageView[] sparkles = new ImageView[SPARKLES.length];
		private final TextView label;
		private final LinearLayout tip;
		private final TextView tipText;
		private int tipShown = 0;

		private float logoLeft;
		private float logoTop;
		private float logoScale = 1f;
		private final RectF bar = new RectF();
		private float barAlpha;

		private final Paint background = new Paint(Paint.ANTI_ALIAS_FLAG);
		private final Paint blush = new Paint(Paint.ANTI_ALIAS_FLAG);
		private final Paint pattern = new Paint(Paint.ANTI_ALIAS_FLAG);
		private final Paint glow = new Paint(Paint.ANTI_ALIAS_FLAG);
		private final Paint barPaint = new Paint(Paint.ANTI_ALIAS_FLAG);
		private final Paint barFill = new Paint(Paint.ANTI_ALIAS_FLAG);
		private final Paint barStripes = new Paint(Paint.ANTI_ALIAS_FLAG);
		private final Paint barBorder = new Paint(Paint.ANTI_ALIAS_FLAG);
		private final Matrix shaderMove = new Matrix();
		private final RectF rect = new RectF();
		private Shader patternShader;
		private Shader stripesShader;
		private final float patternTile;
		private float glowRadius;

		LoaderView(Context context) {
			super(context);
			dp = getResources().getDisplayMetrics().density;
			setWillNotDraw(false);
			setClickable(true);  // Touches wait for the game.
			setContentDescription("Loading");
			patternTile = Math.round(200 * dp);

			shield = layer(context, R.drawable.loader_shield);
			star = layer(context, R.drawable.loader_star);
			wordmark = layer(context, R.drawable.loader_wordmark);
			ribbon = layer(context, R.drawable.loader_ribbon);
			for (int i = 0; i < sparkles.length; i++) {
				sparkles[i] = layer(context, R.drawable.loader_sparkle);
				sparkles[i].setColorFilter(SPARKLE_COLORS[i], PorterDuff.Mode.MULTIPLY);
			}

			Typeface font = loadFont(context);
			label = new TextView(context);
			label.setText("Loading the battlefield…");
			label.setTextColor(PAPER);
			label.setTypeface(font);
			label.setTextSize(TypedValue.COMPLEX_UNIT_DIP, 18);
			label.setLetterSpacing(0.03f);
			label.setSingleLine(true);
			label.setShadowLayer(0.01f, 0, 3 * dp, 0x99080518);
			addView(label);

			tip = new LinearLayout(context);
			tip.setOrientation(LinearLayout.HORIZONTAL);
			tip.setGravity(Gravity.CENTER_VERTICAL);
			tip.setMinimumHeight(Math.round(52 * dp));
			tip.setPadding(px(10), px(10), px(16), px(10));
			GradientDrawable tipBox = new GradientDrawable();
			tipBox.setColor(0x14FFFFFF);
			tipBox.setStroke(px(2), 0x24FFFFFF);
			tipBox.setCornerRadius(18 * dp);
			tip.setBackground(tipBox);
			TextView badge = new TextView(context);
			badge.setText("TIP");
			badge.setTextColor(Color.WHITE);
			badge.setTypeface(font);
			badge.setTextSize(TypedValue.COMPLEX_UNIT_DIP, 15);
			badge.setLetterSpacing(0.06f);
			badge.setPadding(px(10), px(6), px(10), px(5));
			GradientDrawable badgeBox = new GradientDrawable();
			badgeBox.setColor(PINK);
			badgeBox.setCornerRadius(10 * dp);
			badge.setBackground(badgeBox);
			LinearLayout.LayoutParams badgeSpace = new LinearLayout.LayoutParams(LayoutParams.WRAP_CONTENT, LayoutParams.WRAP_CONTENT);
			badgeSpace.setMarginEnd(px(12));
			tip.addView(badge, badgeSpace);
			tipText = new TextView(context);
			tipText.setText(TIPS[0]);
			tipText.setTextColor(0xFFECE6FF);
			tipText.setTypeface(Typeface.create("sans-serif-medium", Typeface.NORMAL));
			tipText.setTextSize(TypedValue.COMPLEX_UNIT_DIP, 15);
			tip.addView(tipText, new LinearLayout.LayoutParams(0, LayoutParams.WRAP_CONTENT, 1f));
			addView(tip);

			barPaint.setStyle(Paint.Style.FILL);
			barBorder.setStyle(Paint.Style.STROKE);
			barBorder.setStrokeWidth(4 * dp);
			barBorder.setColor(PAPER);
			float stripe = 20 * dp / (float) Math.sqrt(2);
			stripesShader = new LinearGradient(0, 0, stripe, stripe,
				new int[] {0x52FFFFFF, 0x52FFFFFF, 0x00FFFFFF, 0x00FFFFFF},
				new float[] {0f, 0.5f, 0.5f, 1f}, Shader.TileMode.REPEAT);
			barStripes.setShader(stripesShader);
			patternShader = new BitmapShader(patternBitmap(), Shader.TileMode.REPEAT, Shader.TileMode.REPEAT);
			pattern.setShader(patternShader);
			pattern.setAlpha(140);  // 0.55
			apply();
		}

		private ImageView layer(Context context, int drawable) {
			ImageView view = new ImageView(context);
			view.setImageResource(drawable);
			view.setScaleType(ImageView.ScaleType.FIT_XY);
			addView(view);
			return view;
		}

		private Typeface loadFont(Context context) {
			try {
				Typeface font = ResourcesCompat.getFont(context, R.font.loader_font);
				if (font != null) {
					return font;
				}
			} catch (Throwable e) {
				Log.w(TAG, "No loader font", e);
			}
			return Typeface.DEFAULT_BOLD;
		}

		private int px(float value) {
			return Math.round(value * dp);
		}

		/** The web loader's drifting confetti of tiny stars, chips and dots: a 200 unit tile. */
		private Bitmap patternBitmap() {
			int size = (int) patternTile;
			Bitmap bitmap = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888);
			Canvas canvas = new Canvas(bitmap);
			canvas.scale(size / 200f, size / 200f);
			Paint paint = new Paint(Paint.ANTI_ALIAS_FLAG);

			Path starShape = new Path();
			starShape.moveTo(30, 20);
			float[][] points = {{5, 10}, {11, 1}, {-8, 8}, {2, 11}, {-10, -5}, {-10, 5}, {2, -11}, {-8, -8}, {11, -1}};
			for (float[] point : points) {
				starShape.rLineTo(point[0], point[1]);
			}
			starShape.close();
			paint.setColor(tint(YELLOW, 0.35f));
			canvas.drawPath(starShape, paint);

			paint.setColor(tint(BLUE, 0.35f));
			canvas.save();
			canvas.rotate(-12, 133, 50);
			canvas.drawRoundRect(new RectF(120, 40, 146, 60), 6, 6, paint);
			canvas.restore();

			paint.setColor(tint(PINK, 0.4f));
			canvas.drawCircle(160, 150, 6, paint);
			paint.setColor(tint(MINT, 0.45f));
			canvas.drawCircle(60, 130, 4, paint);

			Path gleam = new Path();
			gleam.moveTo(100, 160);
			gleam.rQuadTo(3, 9, 12, 12);
			gleam.rQuadTo(-9, 3, -12, 12);
			gleam.rQuadTo(-3, -9, -12, -12);
			gleam.rQuadTo(9, -3, 12, -12);
			gleam.close();
			paint.setColor(tint(PAPER, 0.35f));
			canvas.drawPath(gleam, paint);

			paint.setColor(tint(PINK, 0.3f));
			canvas.save();
			canvas.rotate(18, 29, 177);
			canvas.drawRoundRect(new RectF(20, 170, 38, 184), 4, 4, paint);
			canvas.restore();
			return bitmap;
		}

		private static int tint(int color, float alpha) {
			return Color.argb(Math.round(alpha * 255), Color.red(color), Color.green(color), Color.blue(color));
		}

		void start() {
			clock.setTimeListener(this);
			clock.start();
		}

		void finish() {
			if (finishedAt < 0f) {
				finishedAt = time;
				setClickable(false);
				// If the animation clock has stopped, nothing else would take the loader away.
				postDelayed(this::removeNow, 2000);
			}
		}

		void removeNow() {
			if (removed) {
				return;
			}
			removed = true;
			clock.cancel();
			clock.setTimeListener(null);
			if (current == this) {
				current = null;
			}
			ViewGroup parent = (ViewGroup) getParent();
			if (parent != null) {
				parent.removeView(this);
			}
		}

		@Override
		protected void onDetachedFromWindow() {
			super.onDetachedFromWindow();
			clock.cancel();
		}

		@Override
		public void onTimeUpdate(TimeAnimator animation, long totalTime, long deltaTime) {
			try {
				time = totalTime / 1000f;
				apply();
				invalidate();
				if (finishedAt >= 0f && time - finishedAt >= FADE_AFTER + FADE_SECONDS) {
					removeNow();
				}
			} catch (Throwable e) {
				Log.w(TAG, "Loader stopped", e);
				removeNow();
			}
		}

		// --- Layout -----------------------------------------------------------------------------

		@Override
		protected void onMeasure(int widthSpec, int heightSpec) {
			int width = MeasureSpec.getSize(widthSpec);
			int height = MeasureSpec.getSize(heightSpec);
			setMeasuredDimension(width, height);
			boolean tall = height >= MIN_TALL_DP * dp;
			float logoWidth = tall
				? Math.min(Math.min(0.86f * width, 600 * dp), 0.52f * height * LOGO_WIDTH / LOGO_HEIGHT)
				: Math.min(Math.min(0.70f * width, 520 * dp), 0.56f * height * LOGO_WIDTH / LOGO_HEIGHT);
			logoScale = logoWidth / LOGO_WIDTH;
			float logoHeight = LOGO_HEIGHT * logoScale;

			measureLayer(shield, SHIELD);
			measureLayer(star, STAR);
			measureLayer(wordmark, WORDMARK);
			measureLayer(ribbon, RIBBON);
			for (int i = 0; i < sparkles.length; i++) {
				int box = Math.round(SPARKLES[i][2] * SPARKLE_BOX * logoScale);
				sparkles[i].measure(exactly(box), exactly(box));
			}

			float barWidth = Math.min(0.8f * width, 440 * dp);
			float barHeight = 28 * dp;
			label.measure(MeasureSpec.makeMeasureSpec(Math.round(barWidth), MeasureSpec.AT_MOST), MeasureSpec.UNSPECIFIED);
			tip.setVisibility(tall ? VISIBLE : GONE);
			if (tall) {
				tip.measure(MeasureSpec.makeMeasureSpec(Math.round(Math.min(0.88f * width, 520 * dp)), MeasureSpec.EXACTLY), MeasureSpec.UNSPECIFIED);
			}

			float gap = Math.max(10 * dp, Math.min(0.026f * height, 26 * dp));
			float total = logoHeight + gap + barHeight + gap - 6 * dp + label.getMeasuredHeight();
			if (tall) {
				total += gap + tip.getMeasuredHeight();
			}
			logoLeft = (width - logoWidth) / 2f;
			logoTop = Math.max(0f, (height - total) / 2f);
			float barTop = logoTop + logoHeight + gap;
			bar.set((width - barWidth) / 2f, barTop, (width + barWidth) / 2f, barTop + barHeight);
		}

		private void measureLayer(View view, float[] box) {
			view.measure(exactly(Math.round(box[2] * logoScale)), exactly(Math.round(box[3] * logoScale)));
		}

		private static int exactly(int size) {
			return MeasureSpec.makeMeasureSpec(size, MeasureSpec.EXACTLY);
		}

		@Override
		protected void onLayout(boolean changed, int left, int top, int right, int bottom) {
			placeLayer(shield, SHIELD, 0.5f, 0.7f);
			placeLayer(star, STAR, (500 - STAR[0]) / STAR[2], (196 - STAR[1]) / STAR[3]);
			placeLayer(wordmark, WORDMARK, 0.5f, 0.85f);
			placeLayer(ribbon, RIBBON, 0.5f, 0.5f);
			for (int i = 0; i < sparkles.length; i++) {
				int box = sparkles[i].getMeasuredWidth();
				int x = Math.round(logoLeft + SPARKLES[i][0] * logoScale - box / 2f);
				int y = Math.round(logoTop + SPARKLES[i][1] * logoScale - box / 2f);
				sparkles[i].layout(x, y, x + box, y + box);
				sparkles[i].setPivotX(box / 2f);
				sparkles[i].setPivotY(box / 2f);
			}
			int labelLeft = Math.round(bar.left);
			int labelTop = Math.round(bar.bottom + Math.max(10 * dp, Math.min(0.026f * getHeight(), 26 * dp)) - 6 * dp);
			label.layout(labelLeft, labelTop, labelLeft + label.getMeasuredWidth(), labelTop + label.getMeasuredHeight());
			if (tip.getVisibility() == VISIBLE) {
				int tipLeft = Math.round((getWidth() - tip.getMeasuredWidth()) / 2f);
				int tipTop = Math.round(labelTop + label.getMeasuredHeight() + Math.max(10 * dp, Math.min(0.026f * getHeight(), 26 * dp)));
				tip.layout(tipLeft, tipTop, tipLeft + tip.getMeasuredWidth(), tipTop + tip.getMeasuredHeight());
			}
		}

		private void placeLayer(View view, float[] box, float pivotX, float pivotY) {
			int x = Math.round(logoLeft + box[0] * logoScale);
			int y = Math.round(logoTop + box[1] * logoScale);
			view.layout(x, y, x + view.getMeasuredWidth(), y + view.getMeasuredHeight());
			view.setPivotX(view.getMeasuredWidth() * pivotX);
			view.setPivotY(view.getMeasuredHeight() * pivotY);
		}

		@Override
		protected void onSizeChanged(int width, int height, int oldWidth, int oldHeight) {
			super.onSizeChanged(width, height, oldWidth, oldHeight);
			if (width <= 0 || height <= 0) {
				return;
			}
			float big = Math.max(width, height);
			background.setShader(new RadialGradient(width / 2f, height * 0.3f, big * 0.75f,
				new int[] {0xFF4A2F94, 0xFF2C2166, NIGHT}, new float[] {0f, 0.48f, 1f}, Shader.TileMode.CLAMP));
			blush.setShader(new RadialGradient(width / 2f, height * 0.38f, big * 0.4f,
				tint(PINK, 0.22f), tint(PINK, 0f), Shader.TileMode.CLAMP));
			glowRadius = Math.min(1.2f * width, 900 * dp) / 2f;
			glow.setShader(new RadialGradient(0, 0, glowRadius,
				new int[] {tint(YELLOW, 0.22f), tint(YELLOW, 0.05f), tint(YELLOW, 0f)}, new float[] {0f, 0.4f, 0.65f}, Shader.TileMode.CLAMP));
			barFill.setShader(new LinearGradient(0, bar.top, 0, bar.bottom,
				new int[] {0xFFFFF1A0, YELLOW, GOLD}, new float[] {0f, 0.45f, 1f}, Shader.TileMode.CLAMP));
		}

		// --- Animation --------------------------------------------------------------------------

		private static float clamp(float value) {
			return Math.max(0f, Math.min(1f, value));
		}

		private static float backOut(float value) {
			float x = clamp(value) - 1f;
			return 1f + 2.70158f * x * x * x + 1.70158f * x * x;
		}

		private static float cubicOut(float value) {
			float x = 1f - clamp(value);
			return 1f - x * x * x;
		}

		private static float sine(float value) {
			return (float) (1.0 - Math.cos(Math.PI * clamp(value))) / 2f;
		}

		/** 0 up to 1 and back, every `seconds`. */
		private static float wave(float value, float seconds) {
			return value <= 0f ? 0f : (float) (1.0 - Math.cos(2.0 * Math.PI * value / seconds)) / 2f;
		}

		private static float mix(float from, float to, float amount) {
			return from + (to - from) * amount;
		}

		private static void scale(View view, float x, float y) {
			view.setScaleX(x);
			view.setScaleY(y);
		}

		private void apply() {
			float idle = time - INTRO_END;
			float lift = -12f * logoScale * wave(idle, FLOAT_SECONDS);

			float entrance = backOut(time / 0.7f);
			scale(shield, entrance, entrance);
			shield.setRotation(-14f * (1f - entrance));

			float starScale = backOut((time - 0.3f) / 0.75f);
			float starTurn = -180f * (1f - cubicOut((time - 0.3f) / 0.75f));
			if (idle > 0f) {
				// Holds, grows and twists, overshoots back, settles, rests.
				float beat = idle % 3.29f;
				if (beat >= 1.6f && beat < 1.82f) {
					float p = sine((beat - 1.6f) / 0.22f);
					starScale = mix(1f, 1.14f, p);
					starTurn = mix(0f, 10f, p);
				} else if (beat >= 1.82f && beat < 2.04f) {
					float p = sine((beat - 1.82f) / 0.22f);
					starScale = mix(1.14f, 0.96f, p);
					starTurn = mix(10f, -4f, p);
				} else if (beat >= 2.04f && beat < 2.29f) {
					float p = sine((beat - 2.04f) / 0.25f);
					starScale = mix(0.96f, 1f, p);
					starTurn = mix(-4f, 0f, p);
				}
			}
			scale(star, starScale, starScale);
			star.setRotation(starTurn);

			wordmark.setAlpha(clamp((time - 0.5f) / 0.15f));
			float squash = backOut((time - 0.5f) / 0.32f);
			float settle = sine((time - 0.82f) / 0.22f);
			scale(wordmark, mix(mix(0.3f, 1.06f, squash), 1f, settle), mix(mix(0.1f, 0.92f, squash), 1f, settle));

			ribbon.setAlpha(clamp((time - 0.95f) / 0.2f));
			float swing = backOut((time - 0.95f) / 0.7f);
			float ribbonScale = mix(0.2f, 1f, swing);
			scale(ribbon, ribbonScale, ribbonScale);
			ribbon.setRotation(-28f * (1f - swing) + 1.6f * wave(idle, FLOAT_SECONDS));

			shield.setTranslationY(lift);
			star.setTranslationY(lift);
			wordmark.setTranslationY(lift);
			ribbon.setTranslationY(lift);
			for (int i = 0; i < sparkles.length; i++) {
				// Twists in upright, holds, and twists out, as on the web loader.
				float beat = time - 1.2f - SPARKLES[i][3];
				float p = beat <= 0f ? 0f : (beat % 2.6f) / 2.6f;
				float size;
				float turn;
				float alpha;
				if (p < 0.4f) {
					size = mix(0.2f, 1f, sine(p / 0.4f));
					turn = mix(-60f, 0f, sine(p / 0.4f));
					alpha = p / 0.4f;
				} else if (p < 0.6f) {
					size = 1f;
					turn = 0f;
					alpha = 1f;
				} else {
					float out = sine((p - 0.6f) / 0.4f);
					size = mix(1f, 0.2f, out);
					turn = mix(0f, 60f, out);
					alpha = 1f - out;
				}
				scale(sparkles[i], size, size);
				sparkles[i].setRotation(turn);
				sparkles[i].setAlpha(beat <= 0f ? 0f : alpha);
				sparkles[i].setTranslationY(lift);
			}

			barAlpha = clamp((time - 1.2f) / 0.3f);
			rise(label, 1.3f);
			if (tip.getVisibility() == VISIBLE) {
				rise(tip, 1.45f);
				float phase = time % TIP_SECONDS;
				int index = (int) (time / TIP_SECONDS) % TIPS.length;
				if (index != tipShown) {
					tipShown = index;
					tipText.setText(TIPS[index]);
				}
				float seen = phase > TIP_SECONDS - TIP_SWAP
					? (TIP_SECONDS - phase) / TIP_SWAP
					: (time > TIP_SECONDS && phase < TIP_SWAP ? phase / TIP_SWAP : 1f);
				tipText.setAlpha(seen);
				tipText.setTranslationY(6 * dp * (1f - seen));
			}
			if (finishedAt >= 0f) {
				setAlpha(1f - clamp((time - finishedAt - FADE_AFTER) / FADE_SECONDS));
			}
		}

		private void rise(View view, float start) {
			float p = (time - start) / 0.6f;
			view.setTranslationY(18 * dp * (1f - backOut(p)));
			view.setAlpha(clamp(p * 2f));
		}

		/** Creeps towards 90 % until the engine has started, as the web loader does when it can't count. */
		private float barProgress() {
			float creep = 0.9f * (1f - (float) Math.exp(-time / 6f));
			return finishedAt < 0f ? creep : mix(creep, 1f, cubicOut((time - finishedAt) / 0.25f));
		}

		@Override
		protected void onDraw(Canvas canvas) {
			int width = getWidth();
			int height = getHeight();
			canvas.drawRect(0, 0, width, height, background);
			canvas.drawRect(0, 0, width, height, blush);

			float drift = (time % 26f) / 26f * patternTile;
			shaderMove.setTranslate(drift, drift);
			patternShader.setLocalMatrix(shaderMove);
			canvas.drawRect(0, 0, width, height, pattern);

			float breath = wave(time, 3.6f);
			float glowScale = mix(0.96f, 1.04f, breath);
			glow.setAlpha(Math.round(mix(0.75f, 1f, breath) * 255));
			canvas.save();
			canvas.translate(width / 2f, height * 0.38f);
			canvas.scale(glowScale, glowScale);
			canvas.drawCircle(0, 0, glowRadius, glow);
			canvas.restore();

			drawBar(canvas);
		}

		/** The web loader's candy progress bar: its stripes keep running while the fill creeps along. */
		private void drawBar(Canvas canvas) {
			if (barAlpha <= 0f) {
				return;
			}
			int alpha = Math.round(barAlpha * 255);
			float radius = bar.height() / 2f;
			float inset = 4 * dp;
			float offset = 18 * dp * (1f - backOut((time - 1.2f) / 0.6f));
			canvas.save();
			canvas.translate(0, offset);

			barPaint.setColor(0x8C080518);
			barPaint.setAlpha(Math.round(0.55f * alpha));
			rect.set(bar.left, bar.top + 6 * dp, bar.right, bar.bottom + 6 * dp);
			canvas.drawRoundRect(rect, radius, radius, barPaint);

			barPaint.setColor(0xFF140F2C);
			barPaint.setAlpha(alpha);
			canvas.drawRoundRect(bar, radius, radius, barPaint);

			float inner = bar.width() - 2 * inset;
			rect.set(bar.left + inset, bar.top + inset, bar.left + inset + Math.max(20 * dp, inner * barProgress()), bar.bottom - inset);
			float round = rect.height() / 2f;
			barFill.setAlpha(alpha);
			canvas.drawRoundRect(rect, round, round, barFill);
			float period = 20 * dp * (float) Math.sqrt(2);
			shaderMove.setTranslate((time % 0.7f) / 0.7f * period, 0);
			stripesShader.setLocalMatrix(shaderMove);
			barStripes.setAlpha(alpha);
			canvas.drawRoundRect(rect, round, round, barStripes);

			barBorder.setAlpha(alpha);
			rect.set(bar.left + inset / 2f, bar.top + inset / 2f, bar.right - inset / 2f, bar.bottom - inset / 2f);
			canvas.drawRoundRect(rect, radius, radius, barBorder);
			canvas.restore();
		}
	}
}
