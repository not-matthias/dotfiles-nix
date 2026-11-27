#!/usr/bin/env bun
/** docs.rs / crates.io lookup CLI. Dependency-free; run with bun. See USAGE. */

import { crateMeta, searchCrates } from "./src/crates-io.ts";
import {
  fetchRustdoc,
  findItem,
  listMembers,
  renderItemBody,
  rootDocs,
  topLevelItems,
  type RustdocDoc,
} from "./src/rustdoc.ts";
import {
  formatItem,
  formatItemNotFound,
  formatMembers,
  formatOverview,
  formatSearch,
} from "./src/format.ts";

const DEFAULT_VERSION = "latest";
const DEFAULT_SEARCH_LIMIT = 10;
const MAX_SEARCH_LIMIT = 30;
const USAGE = `usage:
  docs-rs.ts search <query> [limit]
  docs-rs.ts overview <crate> [version]
  docs-rs.ts item <crate> <path> [version]
  docs-rs.ts members <crate> <path> [version]`;

class UsageError extends Error {}

function need(arg: string | undefined, name: string): string {
  if (!arg) throw new UsageError(`missing <${name}>`);
  return arg;
}

async function loadDoc(crate: string, version: string): Promise<RustdocDoc> {
  const doc = await fetchRustdoc(crate, version);
  if (doc) return doc;
  throw new Error(
    `structured rustdoc JSON not available for ${crate}@${version}; try version "latest" or browse https://docs.rs/${crate}/${version}/`,
  );
}

async function run(argv: string[]): Promise<string> {
  const [command, ...args] = argv;
  switch (command) {
    case "search": {
      const query = need(args[0], "query");
      const limit = Math.min(Number(args[1] ?? DEFAULT_SEARCH_LIMIT), MAX_SEARCH_LIMIT);
      return formatSearch(query, await searchCrates(query, limit));
    }
    case "overview": {
      const crate = need(args[0], "crate");
      const version = args[1] ?? DEFAULT_VERSION;
      const meta = await crateMeta(crate);
      const doc = await fetchRustdoc(crate, version);
      const rustdoc = doc ? { rootDocs: rootDocs(doc), topLevel: topLevelItems(doc) } : null;
      return formatOverview(meta, rustdoc, version);
    }
    case "item":
    case "members": {
      const crate = need(args[0], "crate");
      const path = need(args[1], "path");
      const version = args[2] ?? DEFAULT_VERSION;
      const doc = await loadDoc(crate, version);
      const { hit, suggestions } = findItem(doc, path);
      if (!hit) return formatItemNotFound(crate, path, suggestions);
      if (command === "members") return formatMembers(crate, version, hit, listMembers(doc, hit));
      const item = doc.index[hit.id];
      const deprecation = item?.deprecation;
      return formatItem(
        crate,
        version,
        hit,
        renderItemBody(doc, hit),
        item?.docs ?? "",
        deprecation?.note ?? (deprecation ? "deprecated" : null),
        deprecation?.since ?? null,
      );
    }
    default:
      throw new UsageError(command ? `unknown command: ${command}` : "missing command");
  }
}

try {
  console.log(await run(process.argv.slice(2)));
} catch (e) {
  const message = e instanceof Error ? e.message : String(e);
  console.error(e instanceof UsageError ? `${message}\n${USAGE}` : `docs.rs error: ${message}`);
  process.exit(e instanceof UsageError ? 2 : 1);
}
