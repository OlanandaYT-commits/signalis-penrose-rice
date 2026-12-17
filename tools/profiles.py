"""Colour profiles of Penrose: one table that every other generator reads.

Each profile has the same roles. `accent` is always a red: it marks only
"current or selected", and text on it is `on_accent`.
Profile "penrose" is the original palette and must stay as it is.
"""

ORDER = ["penrose", "medbay", "amber", "poster", "frost"]

# names: [Russian, English, one-line mood in Russian, in English]
PROFILES = {
    "penrose": {
        "name": ["Penrose", "Penrose"],
        "mood": ["Тёмная, зелёно-серая, красный акцент", "Dark green-grey with a red accent"],
        "mode": "dark",
        "bg": "#101413", "panel": "#19201E", "hover": "#303B35", "line": "#45534C", "sel": "#3B4741",
        "fg": "#E4DFD3", "fg2": "#ADB9B1", "muted": "#808F88",
        "accent": "#DF6056", "on_accent": "#101413",
        "secondary": "#ABBBB4", "tertiary": "#B8B786", "warn": "#F4977C",
        "normal": ["#19201E", "#DF6056", "#A6BFAB", "#CFBC8C", "#9BACBD", "#BDA1B1", "#94B9B6", "#E4DFD3"],
        "bright": ["#788780", "#F48A7F", "#C6DCC7", "#E0D2AC", "#B8CADC", "#D9BAC9", "#B4D2CF", "#F3EEE5"],
    },
    "medbay": {
        "name": ["Лазарет", "Medbay"],
        "mood": ["Холодный бирюзовый, как карточки лазарета", "Cold teal, like infirmary ID cards"],
        "mode": "dark",
        "bg": "#0A1819", "panel": "#112426", "hover": "#1D3D3F", "line": "#4A7A7B", "sel": "#26494B",
        "fg": "#DCEFEA", "fg2": "#A9CBC6", "muted": "#7FABA7",
        "accent": "#E5594B", "on_accent": "#0A1819",
        "secondary": "#7FD1C7", "tertiary": "#9ED8B4", "warn": "#F2A07E",
        "normal": ["#112426", "#E5594B", "#8FD3A6", "#D9C98A", "#7FB4D6", "#C79ACB", "#6FD6CC", "#DCEFEA"],
        "bright": ["#6E9894", "#F58A7C", "#B2E6C3", "#EADDA8", "#A4CFEA", "#DDB8E0", "#9BEAE2", "#F1FAF7"],
    },
    "amber": {
        "name": ["Янтарь", "Amber"],
        "mood": ["Тёплый янтарный терминал на тёмно-коричневом", "Warm amber terminal on dark brown"],
        "mode": "dark",
        "bg": "#130D07", "panel": "#1E150B", "hover": "#38250F", "line": "#80592A", "sel": "#4D3413",
        "fg": "#FFB84D", "fg2": "#DDA044", "muted": "#B27E31",
        "accent": "#F2493A", "on_accent": "#130D07",
        "secondary": "#EBA83F", "tertiary": "#C9B458", "warn": "#FF8A5C",
        "normal": ["#1E150B", "#F2493A", "#B5C45A", "#E9C04E", "#8FB0C8", "#C99AA8", "#7FC4B0", "#FFB84D"],
        "bright": ["#A27934", "#FF7A68", "#D2DE80", "#FFD983", "#B2CDE0", "#E3B8C4", "#A6DCCB", "#FFD595"],
    },
    "poster": {
        "name": ["Плакат", "Poster"],
        "mood": ["Светлая: кремовая бумага и красная краска", "Light: cream paper and red ink"],
        "mode": "light",
        "bg": "#EFE6D0", "panel": "#E4D9BC", "hover": "#D4C7A2", "line": "#857852", "sel": "#CBBC93",
        "fg": "#1F1A16", "fg2": "#463D32", "muted": "#66593F",
        "accent": "#B3261E", "on_accent": "#F7F0DF",
        "secondary": "#3A5A52", "tertiary": "#76571A", "warn": "#9E3017",
        "normal": ["#1F1A16", "#B3261E", "#3C6A38", "#7A5A10", "#2C5A88", "#7F4376", "#1D6767", "#66593F"],
        "bright": ["#5A4E37", "#9C1F18", "#2E5A2B", "#654A0C", "#214B75", "#6A3562", "#155252", "#3A3128"],
    },
    "frost": {
        "name": ["Иней", "Frost"],
        "mood": ["Светлая, холодная серо-белая", "Light, cold grey-white"],
        "mode": "light",
        "bg": "#E8ECEF", "panel": "#DBE1E6", "hover": "#C9D2D9", "line": "#74818C", "sel": "#B9C5CE",
        "fg": "#141B21", "fg2": "#36424C", "muted": "#505D68",
        "accent": "#C4302B", "on_accent": "#F8FAFB",
        "secondary": "#2C5878", "tertiary": "#51626F", "warn": "#B03418",
        "normal": ["#141B21", "#C4302B", "#2F6B45", "#7A5A12", "#285E96", "#7A4A8A", "#1D6C74", "#505D68"],
        "bright": ["#46525C", "#A52620", "#235536", "#654A0C", "#1E4C7E", "#653A74", "#13565D", "#2A343D"],
    },
}


# Colours of the lock-screen card ("access pass"): paper, the ink on it, a
# softer ink for labels, and a dark field for the password.
CARD = {'penrose': {'paper': '#E4DFD3', 'ink': '#101413', 'soft': '#303B35', 'label': '#45534C', 'dim': '#ADB9B1', 'head': '#45534C', 'head_fg': '#E4DFD3', 'ink_warn': '#F4977C', 'ink_accent': '#DF6056'},
    'medbay': {'paper': '#DCEFEA', 'ink': '#0A1819', 'soft': '#1D3D3F', 'label': '#3A6465', 'dim': '#A9CBC6', 'head': '#2C5859', 'head_fg': '#DCEFEA', 'ink_warn': '#F2A07E', 'ink_accent': '#E5594B'},
    'amber': {'paper': '#FFB84D', 'ink': '#130D07', 'soft': '#38250F', 'label': '#5E3F10', 'dim': '#C98A2E', 'head': '#38250F', 'head_fg': '#FFB84D', 'ink_warn': '#FF8A5C', 'ink_accent': '#F2493A'},
    'poster': {'paper': '#F8F2E2', 'ink': '#1F1A16', 'soft': '#463D32', 'label': '#66593F', 'dim': '#CBBC93', 'head': '#463D32', 'head_fg': '#F8F2E2', 'ink_warn': '#F4977C', 'ink_accent': '#F0705F'},
    'frost': {'paper': '#F6F8FA', 'ink': '#141B21', 'soft': '#36424C', 'label': '#505D68', 'dim': '#B9C5CE', 'head': '#36424C', 'head_fg': '#F6F8FA', 'ink_warn': '#F4977C', 'ink_accent': '#F0705F'}}
for _id, _c in CARD.items():
    PROFILES[_id]["card"] = _c


def _lin(c):
    c /= 255
    return c / 12.92 if c <= 0.03928 else ((c + 0.055) / 1.055) ** 2.4


def lum(h):
    h = h.lstrip("#")
    r, g, b = (int(h[i:i + 2], 16) for i in (0, 2, 4))
    return 0.2126 * _lin(r) + 0.7152 * _lin(g) + 0.0722 * _lin(b)


def contrast(a, b):
    la, lb = sorted((lum(a), lum(b)), reverse=True)
    return (la + 0.05) / (lb + 0.05)


def check():
    """Returns a list of (profile, what, ratio) that miss the target."""
    bad = []
    for pid, p in PROFILES.items():
        def need(what, a, b, goal):
            r = contrast(a, b)
            if r < goal:
                bad.append((pid, what, round(r, 2), goal))
        for surf in ("bg", "panel"):
            need(f"fg on {surf}", p["fg"], p[surf], 7)
            need(f"fg2 on {surf}", p["fg2"], p[surf], 4.5)
            need(f"muted on {surf}", p["muted"], p[surf], 4.5)
            need(f"accent on {surf}", p["accent"], p[surf], 3)
            need(f"secondary on {surf}", p["secondary"], p[surf], 4.5)
            need(f"warn on {surf}", p["warn"], p[surf], 4.5)
        need("fg on hover", p["fg"], p["hover"], 4.5)
        need("fg on sel", p["fg"], p["sel"], 4.5)
        need("on_accent on accent", p["on_accent"], p["accent"], 4.5)
        if pid != "penrose":
            need("line on bg", p["line"], p["bg"], 3)
        for i, n in enumerate(["black", "red", "green", "yellow", "blue", "magenta", "cyan", "white"]):
            if i == 0:
                continue
            need(f"terminal {n}", p["normal"][i], p["bg"], 4.5)
            need(f"terminal bright {n}", p["bright"][i], p["bg"], 4.5)
        need("terminal bright black", p["bright"][0], p["bg"], 4.5)
        c = p["card"]
        need("card ink on paper", c["ink"], c["paper"], 7)
        need("card soft on paper", c["soft"], c["paper"], 7)
        need("card label on paper", c["label"], c["paper"], 4.5)
        need("card head text on head", c["head_fg"], c["head"], 4.5)
        need("card paper on ink (field text)", c["paper"], c["ink"], 7)
        need("card muted-ish dim vs paper", c["dim"], c["paper"], 1.3)
        need("card warn on ink", c["ink_warn"], c["ink"], 4.5)
        need("card accent on ink", c["ink_accent"], c["ink"], 3)
        need("card accent on paper (stamp)", p["accent"], c["paper"], 2.0)
    return bad


if __name__ == "__main__":
    for b in check():
        print(b)
    print("done")
