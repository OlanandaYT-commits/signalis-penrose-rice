.pragma library

// Which of the Penrose colour profiles suits a picture. The profiles are
// ready-made and contrast-checked (tools/profiles.py), so whatever the
// picture, text stays readable.
//
// `colors` are the picture's main colours as {r, g, b} in 0..1. Returns a
// profile id, or "" when there is nothing to judge by.
function pick(colors) {
    if (!colors || colors.length === 0)
        return "";
    let light = 0, warm = 0, cool = 0, green = 0;
    for (let i = 0; i < colors.length; i++) {
        const r = colors[i].r, g = colors[i].g, b = colors[i].b;
        const max = Math.max(r, g, b), chroma = max - Math.min(r, g, b);
        light += 0.2126 * r + 0.7152 * g + 0.0722 * b;
        if (chroma === 0)
            continue;
        let hue = max === r ? (g - b) / chroma : max === g ? (b - r) / chroma + 2 : (r - g) / chroma + 4;
        hue = (hue * 60 + 360) % 360;
        // Each colour weighs as much as it is colourful: greys say nothing.
        if (hue >= 10 && hue < 70)
            warm += chroma;          // orange, brown, yellow
        else if (hue >= 165 && hue < 260)
            cool += chroma;          // teal, blue
        else
            green += chroma;         // green, red, violet: the plain Penrose
    }
    const n = colors.length;
    light /= n;
    warm /= n;
    cool /= n;
    green /= n;
    if (light > 0.55)
        return warm > cool && warm > 0.04 ? "poster" : "frost";
    // Below this the picture is as good as grey.
    const least = 0.04;
    if (warm >= least && warm > cool && warm > green)
        return "amber";
    if (cool >= least && cool > green)
        return "medbay";
    return "penrose";
}
