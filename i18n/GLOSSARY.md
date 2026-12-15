# Translating Salpak Generals!

The game's English lines are the keys (`i18n/source.json`, made by `tools/i18n/extract.py`); each
language's file `i18n/<code>.json` maps every English line to its translation. Languages: Filipino
(`fil`), Spanish for Latin America (`es`), Portuguese for Brazil (`pt`), Indonesian (`id`).
`python tools/i18n/check.py` checks the files.

## Rules

1. **Placeholders stay exactly as they are, in the same order**: `%s`, `%d`, `%02d`, `%+d`, `%.1f`,
   `%%`. The game fills them in by position, so a translation can't swap two of them: rephrase the
   sentence instead. `%s` is usually a player's name, a rank's name, a card's name or a number.
2. Keep `[bbcode]` tags, `{coin}` (draws the credits coin), emoji, line breaks (`\n`) and any
   spaces at the start or end of a line exactly.
3. **Names stay in English** in every language, inside sentences too:
   - the game: Salpak Generals!, Boot Camp, No Ads, XP;
   - the ranks and pieces: Private, Sergeant, 2nd Lieutenant, 1st Lieutenant, Captain, Major,
     Lieutenant Colonel, Colonel, Brigadier General, Major General, Lieutenant General, General,
     General of the Army, 1-star to 5-star General, Spy, Flag (also "your Spy", "their Flag");
   - the AI levels: Rookie, Officer, General;
   - powerup card names (capitalised names such as Spy Card, Freeze, Fortify, Smoke Screen,
     Insurance, Counterspell, Trojan Horse, Sleeper, Barbed Wire, Double March, Decoy, Bunker);
   - shop items, themes, arenas, music and sound pack names; brands (Google Play, Steam, GIPHY).
   The board's pieces show the English rank, so the text must match them.
4. Match the English: sentence case where it uses sentence case, ALL CAPS where it's all caps,
   a question where it asks. Short and friendly, like the English. Buttons stay short: a button's
   translation should be at most about 30 % longer than the English.
5. Speak to the player informally: Spanish `tú`, Portuguese `você`, Indonesian `kamu`, Filipino
   `ikaw/mo`.
6. Unclear line? `where` names the file and line it comes from: read the code around it.

## Words

| English | Filipino (fil) | Spanish (es) | Portuguese (pt) | Indonesian (id) |
|---|---|---|---|---|
| match, game (one) | laban | partida | partida | pertandingan |
| turn | turn | turno | turno / vez | giliran |
| piece | piyesa | pieza | peça | bidak |
| board | board | tablero | tabuleiro | papan |
| square (on the board) | square | casilla | casa | kotak |
| rank | ranggo | rango | patente | pangkat |
| opponent | kalaban | rival | adversário | lawan |
| enemy (pieces) | kalaban | enemigo | inimigo | musuh |
| challenge (two pieces meet) | salpukan | choque | confronto | bentrokan |
| arbiter | arbiter | árbitro | árbitro | wasit |
| set up (place your pieces) | ayusin ang mga piyesa | colocar las piezas | posicionar as peças | atur bidak |
| credits (the coins) | credits | créditos | créditos | kredit |
| powerup, powerup card | powerup, powerup card | poder, carta de poder | poder, carta de poder | powerup, kartu powerup |
| card | card | carta | carta | kartu |
| shop | Shop | tienda | loja | toko |
| cosmetics | cosmetics | cosméticos | cosméticos | kosmetik |
| chips (piece looks) | chips | fichas | fichas | chip |
| taunt | taunt | provocación | provocação | ejekan |
| shoutout | shoutout | shoutout | shoutout | shoutout |
| guild | guild | gremio | guilda | guild |
| friend | kaibigan | amigo | amigo | teman |
| mission | mission | misión | missão | misi |
| achievement | achievement | logro | conquista | pencapaian |
| leaderboard, rankings | leaderboard | clasificación | ranking | papan peringkat |
| season | season | temporada | temporada | musim |
| rematch | rematch | revancha | revanche | tanding ulang |
| resign | sumuko | rendirse | desistir | menyerah |
| level | level | nivel | nível | level |
| streak | streak | racha | sequência | beruntun |
| Ranked | Ranked | Clasificatoria | Ranqueada | Ranked |
| Quick Match | Quick Match | Partida rápida | Partida rápida | Main Cepat |
| Rooms, room | Rooms, room | Salas, sala | Salas, sala | Room, room |
| Play vs AI | Laro vs AI | Jugar contra la IA | Jogar contra a IA | Lawan AI |
| AI | AI | IA | IA | AI |
| How to Play | Paano Laruin | Cómo jugar | Como jogar | Cara Bermain |
| Help & support | Tulong at suporta | Ayuda y soporte | Ajuda e suporte | Bantuan & dukungan |
| Settings | Settings | Configuración | Configurações | Pengaturan |
| Log in / Sign up / Log out | Mag-log in / Mag-sign up / Mag-log out | Iniciar sesión / Registrarse / Cerrar sesión | Entrar / Criar conta / Sair | Masuk / Daftar / Keluar |
| Back / Close / Cancel | Bumalik / Isara / Kanselahin | Volver / Cerrar / Cancelar | Voltar / Fechar / Cancelar | Kembali / Tutup / Batal |
| Claim | I-claim | Reclamar | Resgatar | Klaim |
| Buy / Wear, Use | Bilhin / Gamitin | Comprar / Usar | Comprar / Usar | Beli / Pakai |

**Filipino:** write the Filipino people use in apps and games (like Facebook's and GCash's
Filipino): natural Taglish where players would say the English word (match, level, ranked, shop,
powerup, settings), Filipino for the rest. Not deep or formal Tagalog.
