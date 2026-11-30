// host/common/storage.mjs — where a VM will live: free space, other volumes, unplugged drives.
// Shared by dinghy (WinDinghy) and robodinghy; Node built-ins only.
//
// Exports:
//   expandPath(p)                       "~" and relative paths -> absolute
//   freeBytes(dir)                      free bytes on the volume holding dir (or its nearest existing parent); null if unknown
//   locationInfo(dir)                   { dir, free, volume, external, missingVolume }
//                                         volume         "/Volumes/<name>" when dir is under /Volumes, else null
//                                         external       dir is on another volume than the home folder (external, network)
//                                         missingVolume  dir is under /Volumes/<name> but that volume isn't mounted
//                                                        (mkdir -p would quietly create it on the Mac's own disk)
//   locationProblem(dir)                text if a VM can't live there (unplugged drive, read-only, a file in the way), else null
//   externalNotice(dir, product)        the warning shown when the VM goes on another volume, or null
//   spaceNeeds([{ dir, bytes, what }])  adds up what lands on the same volume and checks each volume once;
//                                       -> { ok, message, rows:[{ dir, free, need }] }

import fs from "node:fs";
import os from "node:os";
import path from "node:path";

const GB = 1024 ** 3;
const gb = b => (b / GB).toFixed(1);

export function expandPath(p) {
    const s = String(p ?? "").trim().replace(/^~(?=\/|$)/, os.homedir());
    return s ? path.resolve(s) : "";
}

function nearestExisting(dir) {
    let d = dir;
    while (d && !fs.existsSync(d)) { const up = path.dirname(d); if (up === d) break; d = up; }
    return d;
}

export function freeBytes(dir) {
    try { const s = fs.statfsSync(nearestExisting(dir)); return s.bavail * s.bsize; } catch { return null; }
}

function volumeOf(dir) {
    const m = String(dir).match(/^\/Volumes\/[^/]+/);
    return m ? m[0] : null;
}

export function locationInfo(dir) {
    const d = expandPath(dir);
    const volume = volumeOf(d);
    const missingVolume = !!volume && !fs.existsSync(volume);
    let external = !!volume && !missingVolume;
    if (!missingVolume) {
        try { external = fs.statSync(nearestExisting(d)).dev !== fs.statSync(os.homedir()).dev; } catch {}
    }
    return { dir: d, free: missingVolume ? null : freeBytes(d), volume, external: external || missingVolume, missingVolume };
}

export function locationProblem(dir) {
    const info = locationInfo(dir);
    if (info.missingVolume) return `The drive ${info.volume} isn't connected. Connect it and try again.`;
    let d = info.dir;
    // A file in the way, or a folder we can't write to, fails here instead of half-way through the install.
    for (let p = d; ; p = path.dirname(p)) {
        if (fs.existsSync(p)) {
            if (!fs.statSync(p).isDirectory()) return `${p} is a file, not a folder.`;
            try { fs.accessSync(p, fs.constants.W_OK); } catch { return `No permission to write in ${p}.`; }
            break;
        }
        if (p === path.dirname(p)) break;
    }
    return null;
}

export function externalNotice(dir, product) {
    const info = locationInfo(dir);
    if (!info.external) return null;
    const where = info.volume ? `${info.volume}` : "that drive";
    return `${product}'s VM will live on ${where}, which isn't this Mac's own disk. It only works while the drive is connected: ` +
        `if it's unplugged or asleep, ${product} can't start the VM, and unplugging it while the VM runs can corrupt it. ` +
        `External drives are also usually slower than the internal SSD.`;
}

// Several things can land on one volume (an SDK and a VM both in the home folder): add them up per
// device so the check says "11 GB needed, 6 GB free" once, not two "enough" answers that don't add up.
export function spaceNeeds(items) {
    const groups = new Map();
    for (const it of items) {
        let key;
        try { key = fs.statSync(nearestExisting(expandPath(it.dir))).dev; } catch { key = it.dir; }
        const g = groups.get(key) ?? { dir: expandPath(it.dir), need: 0, what: [] };
        g.need += it.bytes; g.what.push(it.what);
        groups.set(key, g);
    }
    const rows = [...groups.values()].map(g => ({ dir: g.dir, need: g.need, what: g.what, free: freeBytes(g.dir) }));
    const bad = rows.filter(r => r.free !== null && r.free < r.need);
    if (!bad.length) return { ok: true, message: "", rows };
    const message = bad.map(r => `Not enough free disk space for ${r.what.join(" and ")}: ${gb(r.free)} GB free on the disk holding ${r.dir}, about ${gb(r.need)} GB needed.`).join(" ") +
        " Free up space, or choose another location for the VM.";
    return { ok: false, message, rows };
}
