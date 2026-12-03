const fs = require("fs");
const text = fs.readFileSync("sources/MiniDayZ-PC-main/minidayz_1.4.1/data.js", "utf8");
const data = JSON.parse(text);
const objectTypes = data.project[3];

for (const t of objectTypes) {
    const json = JSON.stringify(t);
    if (json.includes("wolf") || json.includes("deer") || json.includes("rabbit")) {
        console.log("Animal Object:", t[0]);
        const anims = t[7];
        if (anims) {
            for (const a of anims) {
                console.log("  Anim:", a[0], "frames:", a[7].length);
                for (let f = 0; f < a[7].length; f++) {
                    const frame = a[7][f];
                    console.log("    F", f, ":", frame[0], "size:", frame[4], "x", frame[5]);
                }
            }
        }
    }
}
