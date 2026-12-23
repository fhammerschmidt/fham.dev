import { describe, expect, test } from "bun:test";
import { readdir, readFile, stat } from "node:fs/promises";
import { join } from "node:path";
import { parse } from "parse5";
import { render } from "../src/App.res.mjs";

const firstSlug = "2024-11-29-bun-run-init-res-mjs";
const pagePaths = ["index.html", "about/index.html", "blog/index.html", "blog/" + firstSlug + "/index.html", "404.html"];
const nodes = (node) => [node, ...(node.childNodes ?? []).flatMap(nodes)];
const attribute = (node, name) => node.attrs?.find(attr => attr.name === name)?.value;
const text = node => node.nodeName === "#text" ? node.value : (node.childNodes ?? []).map(text).join("");
const html = path => readFile(join("dist", path), "utf8");

describe("static Xote output", () => {
  for (const path of pagePaths) {
    test(path + " has server-rendered layout, metadata and valid local references", async () => {
      const all = nodes(parse(await html(path)));
      expect(all.find(node => node.tagName === "html" && attribute(node, "lang") === "en")).toBeTruthy();
      expect(all.find(node => node.tagName === "header")).toBeTruthy();
      expect(all.find(node => node.tagName === "footer")).toBeTruthy();
      expect(all.filter(node => node.tagName === "script")).toHaveLength(0);
      expect(all.filter(node => node.tagName === "link" && attribute(node, "rel") === "canonical")).toHaveLength(1);
      expect(all.find(node => node.tagName === "link" && attribute(node, "rel") === "stylesheet" && attribute(node, "href") === "/styles.css")).toBeTruthy();
      for (const node of all) {
        for (const name of ["href", "src"]) {
          const value = attribute(node, name);
          if (!value?.startsWith("/") || value.startsWith("//")) continue;
          const path = join("dist", value);
          const info = await stat(path);
          if (info.isDirectory()) expect((await stat(join(path, "index.html"))).isFile()).toBe(true);
        }
      }
    });
  }

  test("home and article preserve Markdown content and code highlighting", async () => {
    const article = all => all.find(node => node.tagName === "article");
    const homepage = nodes(parse(await html("index.html")));
    const post = nodes(parse(await html("blog/" + firstSlug + "/index.html")));
    expect(text(article(post))).toContain("Hello dear reader!");
    expect(text(article(homepage))).toBe(text(article(post)));
    const block = nodes(article(post)).find(node => node.tagName === "code");
    expect(attribute(block, "class")).toContain("language-res");
    expect(text(block)).toContain("switch await myResultPromise");
    expect(nodes(block).some(node => attribute(node, "class")?.includes("hljs-keyword"))).toBe(true);
  });

  test("public data and feed paths remain available", async () => {
    const item = JSON.parse(await html("api/blog/items/" + firstSlug + ".json"));
    expect(item.title).toBe("bun run Init.res.mjs");
    expect(item.date).toBe("Fri, 29 Nov 2024 00:00:00 GMT");
    for (const direction of ["asc", "desc"]) {
      const listing = JSON.parse(await html("api/blog/pages/" + direction + "/0.json"));
      expect(listing.items.some(item => item.slug === firstSlug)).toBe(true);
      expect(await html("api/blog/feeds/" + direction + "/feed.xml")).toContain("<guid isPermaLink=\"false\">" + firstSlug + "</guid>");
    }
    expect(await html("sitemap.xml")).toContain("https://fham.dev/blog/" + firstSlug + "/");
    expect((await html("CNAME")).trim()).toBe("fham.dev");
    expect(await html("styles.css")).toContain("--primary-color:#e6484f");
    expect((await readdir("dist")).filter(file => file.endsWith(".js"))).toHaveLength(0);
  });

  test("new article text and HTML entities render safely", () => {
    const all = nodes(parse(render({
      path: ["blog", "example"], title: "A & B <title>", canonical: "https://fham.dev/blog/example/",
      posts: [{ title: "A & B <title>", slug: "example", body: "<p>Escaped &lt;script&gt; &amp; text</p>" }],
    })));
    expect(text(all.find(node => node.tagName === "title"))).toBe("A & B <title>");
    expect(text(all.find(node => node.tagName === "article"))).toBe("Escaped <script> & text");
    expect(all.some(node => node.tagName === "script")).toBe(false);
  });
});
