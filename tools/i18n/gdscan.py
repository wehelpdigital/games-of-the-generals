"""A small GDScript scanner for the translation tools: finds the string literals in a .gd file that
players read, joining literals split over lines with + ("one " + "line"), and says how each is used.

    for lit in literals(source): lit.text, lit.start, lit.end, lit.line, lit.use, lit.call

`use` is "plain" (shown as is: Godot translates it by itself when a control shows it), "format"
(followed by %: it needs Lang.t() around it), "upper" (followed by .to_upper()), "concat" (joined
with + to something made at run time: Lang.t() too) or "skip" (a key, a comparison, a node or theme
name: not text). `ui_text(lit)` decides whether a literal reads as text.
"""
import re

SKIP_CALLS = {
    "connect", "disconnect", "emit_signal", "get_node", "get_node_or_null", "has_node", "find_child",
    "find_children", "has_meta", "get_meta", "set_meta", "remove_meta", "has", "get", "erase", "set", "get_value",
    "set_value", "has_section_key", "has_section", "add_theme_color_override", "add_theme_constant_override",
    "add_theme_font_override", "add_theme_font_size_override", "add_theme_stylebox_override",
    "add_theme_icon_override", "remove_theme_color_override", "remove_theme_constant_override",
    "remove_theme_font_override", "remove_theme_font_size_override", "remove_theme_stylebox_override",
    "remove_theme_icon_override", "get_theme_color", "get_theme_constant", "get_theme_font", "get_theme_font_size",
    "get_theme_stylebox", "get_theme_icon", "has_theme_color", "has_theme_constant", "has_theme_font",
    "has_theme_stylebox", "has_theme_icon", "has_theme_font_size", "load", "preload", "exists", "print", "prints",
    "printt", "print_debug", "print_rich", "push_error", "push_warning", "printerr", "assert", "has_method", "call",
    "call_deferred", "callv", "is_class", "set_setting", "setting", "get_setting", "get_singleton", "has_singleton",
    "has_feature", "eval", "name_to_tag", "get_slice", "split", "begins_with", "ends_with", "contains", "find",
    "rfind", "replace", "trim_prefix", "trim_suffix", "matchn", "is_action_pressed", "is_action_just_pressed",
    "is_action", "get_children", "play", "buzz", "request", "post", "get_json", "post_json", "put_json", "delete",
    "open_url", "shell_open", "create_timer", "tween_property", "tween_method", "has_signal", "add_user_signal",
    "set_shader_parameter", "get_shader_parameter", "set_instance_shader_parameter", "texture", "icon", "glyph",
    "TileIcon", "new_icon", "sound", "event", "track", "record", "log_event", "remove_at", "count", "set_deferred",
    "get_indexed", "set_indexed", "property_list", "add_to_group", "is_in_group", "get_nodes_in_group",
    "call_group", "has_setting", "get_setting_with_override", "rich_icon",
    "get_cmdline_user_args", "load_resource_pack", "open", "file_exists", "dir_exists_absolute", "make_dir_recursive_absolute",
}
# Calls whose later arguments are style names ("Primary", "Ghost"): only the first argument is text.
STYLED = {"button", "small_button", "candy", "pill", "chip", "badge", "tag"}
# Text that is a name, not a sentence: left as it is in every language.
KEEP = {
    "Salpak Generals!", "Salpakan", "Boot Camp", "No Ads", "Google Play", "Steam", "GIPHY", "Powered by GIPHY",
    "Private", "Sergeant", "2nd Lieutenant", "1st Lieutenant", "Captain", "Major", "Lieutenant Colonel", "Colonel",
    "Brigadier General", "Major General", "Lieutenant General", "General", "General of the Army", "Spy", "Flag",
    "Rookie", "Officer", "OK", "XP", "AI", "GG", "Facebook", "Messenger", "WhatsApp", "X", "Discord", "Google",
    "DragonScaleGames", "Dragon Scale", "Android", "iOS", "Windows", "Linux", "macOS", "PvP",
    # Theme style names (AppTheme), not words on screen.
    "Primary", "Secondary", "Ghost", "Danger", "Success", "Accent", "Card", "Panel", "Bar", "Row", "Button", "Label",
    "Margin", "Old", "Light", "Godot-PoingStudios-Salpakan", "Origin: ",
}


class Lit:
    def __init__(self, text, start, end, line, use, call, first_arg, owner):
        self.text, self.start, self.end, self.line = text, start, end, line
        self.use, self.call, self.first_arg = use, call, first_arg
        self.owner = owner  # The constant whose value holds it ("COUNTRIES"), or "".
        self.key = ""  # In a dictionary: the key it's the value of ("desc"), or "".


def _unescape(body):
    out, i = [], 0
    while i < len(body):
        c = body[i]
        if c == "\\" and i + 1 < len(body):
            n = body[i + 1]
            out.append({"n": "\n", "t": "\t", '"': '"', "'": "'", "\\": "\\", "r": "\r"}.get(n, "\\" + n))
            i += 2
        else:
            out.append(c)
            i += 1
    return "".join(out)


def tokens(src):
    """(kind, value, start, end, line): kinds str, ident, num, op. Comments are dropped."""
    out, i, line, n = [], 0, 1, len(src)
    while i < n:
        c = src[i]
        if c == "\n":
            line += 1
            i += 1
        elif c in " \t\r\\":
            i += 1
        elif c == "#":
            while i < n and src[i] != "\n":
                i += 1
        elif c in "\"'" or (c in "&^r" and i + 1 < n and src[i + 1] in "\"'"):
            start = i
            prefix = ""
            if c in "&^r":
                prefix, i = c, i + 1
            q = src[i]
            triple = src[i:i + 3] == q * 3
            i += 3 if triple else 1
            body_start = i
            while i < n:
                if src[i] == "\\" and prefix != "r":
                    i += 2
                    continue
                if triple and src[i:i + 3] == q * 3:
                    break
                if not triple and src[i] == q:
                    break
                if src[i] == "\n":
                    line += 1
                i += 1
            body = src[body_start:i]
            i += 3 if triple else 1
            kind = "str" if prefix in ("", "r") else "name"
            out.append((kind, body if prefix == "r" else _unescape(body), start, i, line))
        elif c.isalpha() or c == "_":
            start = i
            while i < n and (src[i].isalnum() or src[i] == "_"):
                i += 1
            out.append(("ident", src[start:i], start, i, line))
        elif c.isdigit():
            start = i
            while i < n and (src[i].isalnum() or src[i] in "._"):
                i += 1
            out.append(("num", src[start:i], start, i, line))
        else:
            two = src[i:i + 2]
            if two in ("==", "!=", "<=", ">=", "->", ":=", "+=", "-=", "*=", "/=", "%=", "&&", "||", "**"):
                out.append(("op", two, i, i + 2, line))
                i += 2
            else:
                out.append(("op", c, i, i + 1, line))
                i += 1
    return out


def literals(src):
    toks = tokens(src)
    result = []
    stack = []  # [(bracket, call name, argument index, constant name)]
    i = 0
    while i < len(toks):
        kind, val, start, end, line = toks[i]
        if kind == "op" and val in "([{":
            name = toks[i - 1][1] if val == "(" and i > 0 and toks[i - 1][0] == "ident" else ""
            const = ""
            if not stack and i >= 3 and toks[i - 1][1] in (":=", "=") and toks[i - 3][1] == "const":
                const = toks[i - 2][1]
            elif stack:
                const = stack[0][3]
            stack.append([val, name, 0, const])
            i += 1
            continue
        if kind == "op" and val in ")]}":
            if stack:
                stack.pop()
            i += 1
            continue
        if kind == "op" and val == "," and stack:
            stack[-1][2] += 1
            i += 1
            continue
        if kind != "str":
            i += 1
            continue
        # Join "a" + "b" + "c".
        text, first, last = val, i, i
        while last + 2 < len(toks) and toks[last + 1][:2] == ("op", "+") and toks[last + 2][0] == "str":
            if last + 3 < len(toks) and toks[last + 3][:2] == ("op", "."):
                break  # "a" + "\n".join(x): the second one belongs to the call.
            text += toks[last + 2][1]
            last += 2
        prev = toks[first - 1] if first > 0 else ("op", "", 0, 0, 0)
        nxt = toks[last + 1] if last + 1 < len(toks) else ("op", "", 0, 0, 0)
        nxt2 = toks[last + 2] if last + 2 < len(toks) else ("op", "", 0, 0, 0)
        call, arg = (stack[-1][1], stack[-1][2]) if stack and stack[-1][0] == "(" else ("", -1)
        use = "plain"
        if nxt[1] == ":" or prev[1] in ("==", "!=") or nxt[1] in ("==", "!=", "in") or prev[1] == "match":
            use = "skip"
        elif call in SKIP_CALLS:
            use = "skip"
        elif call in STYLED and arg >= 1:
            use = "skip"
        elif nxt[1] == "%":
            use = "format"
        elif nxt[1] == "." and nxt2[1] == "to_upper":
            use = "upper"
        elif prev[1] in ("+", "+=") or nxt[1] == "+":
            use = "concat"  # Joined with a name or number at run time: the whole line is no key.
        # The line's start: const lines can't call Lang.t().
        line_start = src.rfind("\n", 0, toks[first][2]) + 1
        head = src[line_start:toks[first][2]].strip()
        if use in ("format", "upper", "concat") and (head.startswith("const ") or head.startswith("@export")):
            use = "plain-const"
        owner = stack[0][3] if stack else ""
        lit = Lit(text, toks[first][2], toks[last][3], toks[first][4], use, call, arg == 0, owner)
        if prev[1] == ":" and first >= 2 and toks[first - 2][0] == "str":
            lit.key = toks[first - 2][1]
        result.append(lit)
        i = last + 1
    return result


# Words in capitals that are interface text (headlines, pills, badges), not sound effects, codes or
# constants: translated. (The board's 3D tags and the battle clips' captions stay as they are.)
HEADLINES = {"VICTORY!", "LEVEL UP!", "WINS!", "BLOCKED", "CANCELLED", "CONNECTING", "DEFEAT", "DONE", "DRILLS",
             "ENEMY", "ENLISTED", "FEATURED", "FREE", "FRIENDS", "GENERALS", "JAMMED", "LIVE", "LOCKED", "OFFLINE",
             "POWERUPS", "SETUP", "SHOUTOUT", "YOU"}
_WORD = re.compile(r"[A-Za-z]{2,}")


def ui_text(text):
    """Does this literal read as words a player sees?"""
    t = text.strip()
    if t in HEADLINES:
        return True
    if len(t) < 2 or not _WORD.search(t):
        return False
    if t in KEEP:
        return False
    if re.match(r"^(res|user|uid|https?|market|intent|mailto)[:/]", t) or "://" in t:
        return False
    if re.match(r"^(Accept|Authorization|Content-Type|Origin|User-Agent|X-[A-Za-z-]+):", t) or t in ("HTTP %d", "code %s: %s"):
        return False  # HTTP headers and error codes for support stay as they are.
    if "shader_type" in t:  # shader source code
        return False
    if re.search(r"\(function\s*\(|window\.|document\.", t):  # JavaScript for the browser
        return False
    if re.search(r"\(\?<|\\b|\[A-Za-z\]|\\d", t):  # regular expressions
        return False
    if t.startswith("<") or t.startswith("#") or t.startswith("[") and t.endswith("]") and " " not in t:
        return False
    if re.fullmatch(r"[a-z0-9_./%:\-+|=&?]+", t):  # identifiers, keys, paths, ids
        return False
    if re.fullmatch(r"[A-Z0-9_]+", t) and len(t) > 3:  # CONSTANT_NAMES
        return False
    if re.fullmatch(r"[A-Z0-9]{2,3}", t):  # rank and country codes (PVT, SGT, PH)
        return False
    if re.fullmatch(r"[A-Z0-9][A-Z0-9' -]*[!?.…]+", t):  # comic captions in battle clips (BOOM!, FLAG!)
        return False
    if t.endswith("_") or re.search(r"[A-Za-z]_%", t) or re.fullmatch(r"%s\.%03dZ", t):  # node name prefixes
        return False
    if re.fullmatch(r"[A-Z][a-z0-9]+([A-Z][A-Za-z0-9]*)+", t):  # CamelCase node and class names
        return False
    if re.fullmatch(r"[\w./-]+\.(gd|tscn|tres|png|jpg|svg|ogg|wav|mp3|json|cfg|ttf|otf|gdshader|webp|txt|pck|html|js)", t):
        return False
    if re.fullmatch(r"(%[-+0-9.]*[sdfx%]|\W|\d)+", t):  # only placeholders and punctuation
        return False
    return True
