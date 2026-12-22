import re
from collections import Counter

KEY_PATTERN = re.compile(r"<[^<>]+>|.", re.DOTALL)
NAMED_CHARS = {"<Space>": " ", "<lt>": "<", "<Bar>": "|", "<Bslash>": "\\"}
BACKSPACE_KEYS = ("<BS>", "<C-H>")
LITERAL_KEYS = ("<C-V>", "<C-Q>")
TAB_KEYS = ("<Tab>", "<S-Tab>", "<C-I>")
REGISTER_KEYS = ("<C-R>",)
REGISTER_MODIFIERS = ("<C-R>", "<C-O>", "<C-P>")
LITERAL_CHAR = "\0"
DECIMAL = "0123456789"
OCTAL = "01234567"
HEX = "0123456789abcdefABCDEF"
CODE_FORMATS = {
    "o": (3, OCTAL),
    "O": (3, OCTAL),
    "x": (2, HEX),
    "X": (2, HEX),
    "u": (4, HEX),
    "U": (8, HEX),
}


def to_char(key):
    if key in NAMED_CHARS:
        return NAMED_CHARS[key]
    return key if len(key) == 1 else None


def char_class(char):
    if char.isspace():
        return "space"
    return "word" if char.isalnum() or char == "_" else "symbol"


class CommandLine:
    def __init__(self, exec_keys, abort_keys):
        self.exec_keys = exec_keys
        self.abort_keys = abort_keys
        self.cmd = None
        self.chars = []
        self.counts = Counter()
        self.state = "normal"
        self.digits_left = 0
        self.digits = ""

    def feed(self, key):
        if len(KEY_PATTERN.findall(key)) > 1:
            return None
        match self.state:
            case "literal":
                self.feed_literal(key)
                return None
            case "code" if key in self.digits:
                self.digits_left -= 1
                if self.digits_left == 0:
                    self.state = "normal"
                return None
            case "digraph":
                self.feed_digraph(key)
                return None
            case "register":
                if key not in REGISTER_MODIFIERS:
                    self.state = "expression" if key == "=" else "normal"
                return None
            case "expression":
                if key in self.exec_keys or key in self.abort_keys:
                    self.state = "normal"
                return None
        self.state = "normal"
        return self.feed_normal(key)

    def feed_literal(self, key):
        self.chars.append(LITERAL_CHAR)
        if key in CODE_FORMATS:
            self.digits_left, self.digits = CODE_FORMATS[key]
            self.state = "code"
        elif key in DECIMAL:
            self.digits_left, self.digits = 2, DECIMAL
            self.state = "code"
        else:
            self.state = "normal"

    def feed_digraph(self, key):
        self.digits_left -= 1
        if key in self.abort_keys:
            self.state = "normal"
        elif self.digits_left == 0:
            self.chars.append(LITERAL_CHAR)
            self.state = "normal"

    def feed_normal(self, key):
        if key in self.exec_keys:
            return "exec"
        if key in self.abort_keys:
            return "abort"
        if key in LITERAL_KEYS:
            self.counts["literal"] += 1
            self.state = "literal"
        elif key in TAB_KEYS:
            self.counts["tab"] += 1
        elif key in REGISTER_KEYS:
            self.counts["register"] += 1
            self.state = "register"
        elif key == "<C-K>":
            self.digits_left = 2
            self.state = "digraph"
        elif key in BACKSPACE_KEYS:
            self.counts["backspace"] += 1
            if self.chars:
                self.chars.pop()
        elif key == "<C-U>":
            self.chars.clear()
        elif key == "<C-W>":
            self.delete_word()
        elif (char := to_char(key)) is not None:
            self.chars.append(char)
        return None

    def delete_word(self):
        while self.chars and self.chars[-1].isspace():
            self.chars.pop()
        if not self.chars:
            return
        last_class = char_class(self.chars[-1])
        while self.chars and char_class(self.chars[-1]) == last_class:
            self.chars.pop()
