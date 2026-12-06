// host/guest-agent.mjs: asks the Windows guest for its health, metrics and app list.
//
// Managed VM (QEMU): through the QEMU guest agent (host/guest.mjs). Nothing listens inside Windows; the
// scripts run from payload/server/scripts, are pushed to a temp file for each call, and are the only
// code this module ever runs (SAFE-WD-011: no caller-supplied commands, only the fixed scripts below).
// UTM or a remote host (advanced mode): WinBoat's guest server over HTTP on cfg.apiPort, as before.
//
// Exports (all async, same shapes the WinBoat server returned):
//   health(cfg)   -> { status: "ok" }, or throws
//   version(cfg)  -> { version }
//   metrics(cfg)  -> { cpu: { usage }, ram: { used, total }, disk: { used, total } }   (MB)
//   apps(cfg)     -> [{ Name, Path, Icon, Source, ... }]

import fs from "node:fs";
import path from "node:path";
import crypto from "node:crypto";
import { fileURLToPath } from "node:url";
import * as G from "./guest.mjs";

const HERE = path.dirname(fileURLToPath(import.meta.url));
const SCRIPT_DIRS = [path.join(HERE, "payload", "server", "scripts"), path.join(HERE, "..", "payload", "server", "scripts")];
const HTTP_TIMEOUT_MS = 15000;

export function usesGuestAgent() { return G.backendKind() === "qemu"; }

async function http(cfg, route) {
    const res = await fetch(`http://${cfg.host}:${cfg.apiPort}${route}`, { signal: AbortSignal.timeout(HTTP_TIMEOUT_MS) });
    if (!res.ok) throw new Error(`${route} -> HTTP ${res.status}`);
    return res.json();
}

// SAFE-WD-011: the only scripts this module will ever send to the guest. A name outside this list is refused.
const BUNDLED_SCRIPTS = new Set(["apps.ps1"]);

export function bundledScript(name) {
    if (!BUNDLED_SCRIPTS.has(name)) throw new Error(`Refusing to run "${name}" in the guest: not a bundled script.`);
    for (const d of SCRIPT_DIRS) { try { return fs.readFileSync(path.join(d, name)); } catch {} }
    throw new Error(`The bundled guest script ${name} is missing.`);
}

// Pushes one bundled script, runs it as SYSTEM with its output redirected to a file (the agent caps
// captured output), pulls that file and removes both. Returns the output text.
function runScript(cfg, name) {
    const base = `C:\\Windows\\Temp\\dinghy-${crypto.randomBytes(6).toString("hex")}`;
    const script = `${base}-${name}`, out = `${base}.out`;
    if (!G.push(cfg.vmName, script, bundledScript(name))) throw new Error("Couldn't copy the script to the guest.");
    try {
        const r = G.exec(cfg.vmName, ["powershell.exe", "-NoProfile", "-ExecutionPolicy", "Bypass", "-Command",
            `& '${script}' | Out-File -Encoding utf8 -FilePath '${out}'`], { timeout: 120000 });   // UTF-8 file: a console redirect mangles ® and similar
        if (r.timedOut) throw new Error(`${name} timed out in the guest.`);
        if (r.status !== 0) throw new Error(`${name} failed in the guest (exit ${r.status}).`);
        const buf = G.pull(cfg.vmName, out);
        if (!buf) throw new Error(`Couldn't read ${name}'s output from the guest.`);
        return buf.toString("utf8").replace(/^\uFEFF/, "");
    } finally {
        G.exec(cfg.vmName, ["cmd.exe", "/c", `del ${script} ${out}`], { timeout: 15000 });
    }
}

export async function health(cfg) {
    if (!usesGuestAgent()) return http(cfg, "/health");
    if (!G.agentUp(cfg.vmName)) throw new Error("The guest agent doesn't answer.");
    return { status: "ok" };
}

export async function version(cfg) {
    if (!usesGuestAgent()) return http(cfg, "/version");
    return { version: "guest-agent" };
}

// Same numbers the WinBoat server reported (CPU load percent; RAM and C: in MB).
const METRICS_PS = [
    "$ErrorActionPreference='Stop'",
    "$os = Get-CimInstance Win32_OperatingSystem",
    "$cpu = (Get-CimInstance Win32_Processor | Measure-Object -Property LoadPercentage -Average).Average",
    "$d = Get-CimInstance Win32_LogicalDisk -Filter \"DeviceID='C:'\"",
    "[pscustomobject]@{ cpu = @{ usage = [double]$cpu }; ram = @{ total = [int]($os.TotalVisibleMemorySize / 1024); used = [int](($os.TotalVisibleMemorySize - $os.FreePhysicalMemory) / 1024) }; disk = @{ total = [int]($d.Size / 1MB); used = [int](($d.Size - $d.FreeSpace) / 1MB) } } | ConvertTo-Json -Compress",
].join("; ");

export async function metrics(cfg) {
    if (!usesGuestAgent()) return http(cfg, "/metrics");
    const r = G.ps(cfg.vmName, METRICS_PS, { timeout: 30000 });
    if (r.status !== 0) throw new Error("Couldn't read the guest's metrics.");
    return JSON.parse(r.output.trim().split("\n").pop());
}

// Seconds between the Mac's clock and the guest's, or null when it can't be read. CredSSP fails with
// opaque errors (0x1807) when this grows.
export async function clockSkewSeconds(cfg) {
    try {
        if (usesGuestAgent()) {
            const t = G.guestTimeMs(cfg.vmName);
            return t == null ? null : Math.abs(Date.now() - t) / 1000;
        }
        const res = await fetch(`http://${cfg.host}:${cfg.apiPort}/health`, { signal: AbortSignal.timeout(3000) });
        return Math.abs(Date.now() - new Date(res.headers.get("date")).getTime()) / 1000;
    } catch { return null; }
}

export async function apps(cfg) {
    if (!usesGuestAgent()) return http(cfg, "/apps");
    const out = runScript(cfg, "apps.ps1");
    const list = JSON.parse(out.trim());
    return Array.isArray(list) ? list : [list];   // ConvertTo-Json gives a bare object for one app
}
