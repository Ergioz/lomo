// Parsers of the UI database: an entry file (front matter + sections), a prototype file and the backlog list.
pragma Singleton
import QtQuick

QtObject {
    // An entry is Markdown: a `---` front matter of `key = value` lines (values are TOML strings, numbers or
    // arrays of strings, which are valid JSON), then a description, then `## Follows`, `## Imposes`, `## Drift`
    // (bullet lists) and `## Snippet` (one fenced code block).
    function parse(text) {
        const entry = { meta: {}, description: "", follows: [], imposes: [], drift: [], snippet: "" };
        let body = text || "";
        const fm = /^---\r?\n([\s\S]*?)\r?\n---\r?\n?/.exec(body);
        if (fm) {
            for (const line of fm[1].split("\n")) {
                const kv = /^\s*([A-Za-z0-9_.-]+)\s*=\s*(.+?)\s*$/.exec(line);
                if (!kv) continue;
                try { entry.meta[kv[1]] = JSON.parse(kv[2]); } catch (e) { entry.meta[kv[1]] = kv[2]; }
            }
            body = body.slice(fm[0].length);
        }
        const parts = body.split(/^## /m);
        // A first `# heading` line is the file's map entry (`lomo-map`), not part of the description.
        entry.description = parts[0].split("\n").filter(l => !/^# /.test(l)).join("\n").trim();
        for (let i = 1; i < parts.length; i++) {
            const nl = parts[i].indexOf("\n");
            const title = (nl < 0 ? parts[i] : parts[i].slice(0, nl)).trim().toLowerCase();
            const rest = nl < 0 ? "" : parts[i].slice(nl + 1);
            const bullets = () => rest.split("\n").filter(l => /^\s*- /.test(l)).map(l => l.replace(/^\s*- /, "").trim());
            if (title === "follows") entry.follows = bullets();
            else if (title === "imposes") entry.imposes = bullets();
            else if (title === "drift") entry.drift = bullets();
            else if (title === "snippet") {
                const code = /```[a-z]*\n([\s\S]*?)```/.exec(rest);
                entry.snippet = code ? code[1].replace(/\s+$/, "") : rest.trim();
            }
        }
        return entry;
    }

    // A prototype is Markdown: a `---` front matter (`title`, `specimen` = a file in `qml/prototypes/`, `from`), a `# ` line (its map
    // entry), the question as the text up to `## Candidates`, and under that heading one ```json block: [{ label, note, props }].
    function prototype(text) {
        const p = { meta: {}, question: "", candidates: [] };
        let body = text || "";
        const fm = /^---\r?\n([\s\S]*?)\r?\n---\r?\n?/.exec(body);
        if (fm) {
            for (const line of fm[1].split("\n")) {
                const kv = /^\s*([A-Za-z0-9_.-]+)\s*=\s*(.+?)\s*$/.exec(line);
                if (!kv) continue;
                try { p.meta[kv[1]] = JSON.parse(kv[2]); } catch (e) { p.meta[kv[1]] = kv[2]; }
            }
            body = body.slice(fm[0].length);
        }
        const split = body.split(/^## Candidates\s*$/m);
        p.question = split[0].split("\n").filter(l => !/^# /.test(l)).join("\n").trim();
        if (split.length > 1) {
            const code = /```json\n([\s\S]*?)```/.exec(split[1]);
            if (code) { try { p.candidates = JSON.parse(code[1]); } catch (e) { p.candidates = []; } }
        }
        return p;
    }

    // The queue: lines `- **name** (where it was found): note`.
    function backlog(text) {
        const items = [];
        for (const line of (text || "").split("\n")) {
            const m = /^- \*\*(.+?)\*\*\s*(?:\((.+?)\))?\s*:?\s*(.*)$/.exec(line);
            if (m) items.push({ name: m[1], source: m[2] || "", note: m[3] });
        }
        return items;
    }
}
