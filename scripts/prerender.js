import { cp, mkdir, readdir, readFile, rm, writeFile } from "node:fs/promises";
import { basename, dirname, join } from "node:path";
import { cache } from "@emotion/css";
import frontMatter from "front-matter";
import hljs from "highlight.js";
import rescript from "highlightjs-rescript";
import { Remarkable } from "remarkable";
import { linkify } from "remarkable/dist/cjs/linkify.js";
import { render } from "../src/App.res.mjs";

const baseUrl = "https://fham.dev";
const siteTitle = "fham.dev";
const siteDescription = "Web- and mobile app developer. ReScript. React. React-Native.";
const dist = "dist";
const pageSize = 20;

hljs.registerLanguage("rescript", rescript);
const markdown = new Remarkable("full", {
  html: true,
  xhtmlOut: true,
  langPrefix: "hljs language-",
  highlight(code, language) {
    if (!language) return "";
    return hljs.getLanguage(language)
      ? hljs.highlight(code, { language }).value
      : hljs.highlightAuto(code).value;
  },
});
markdown.use(linkify);

function validateSlug(slug) {
  if (typeof slug !== "string" || !/^[a-zA-Z0-9][a-zA-Z0-9._-]*$/.test(slug)) {
    throw new Error("Invalid post slug: " + slug);
  }
  return slug;
}

async function loadPosts() {
  const directory = "content/blog";
  const entries = await readdir(directory, { withFileTypes: true });
  const posts = await Promise.all(entries
    .filter(entry => entry.isFile() && entry.name.endsWith(".md"))
    .map(async entry => {
      const filename = validateSlug(basename(entry.name, ".md"));
      const { attributes: meta, body } = frontMatter(await readFile(join(directory, entry.name), "utf8"));
      const truncation = body.indexOf("<!--truncate-->");
      const date = meta.date === undefined ? undefined : new Date(meta.date);
      if (date && Number.isNaN(date.getTime())) throw new Error("Invalid post date: " + filename);
      return {
        slug: validateSlug(meta.slug ?? filename),
        filename,
        title: typeof meta.title === "string" ? meta.title : "Untitled",
        date: date?.toUTCString(),
        draft: meta.draft === true,
        meta,
        body: markdown.render(body),
        summary: markdown.render(body.slice(0, truncation === -1 ? 250 : truncation)),
      };
    }));
  const published = posts.filter(post => !post.draft);
  const slugs = new Set();
  for (const post of published) {
    if (slugs.has(post.slug)) throw new Error("Duplicate post slug: " + post.slug);
    slugs.add(post.slug);
  }
  return published.sort((a, b) =>
    (Date.parse(b.date ?? "") || 0) - (Date.parse(a.date ?? "") || 0) ||
    b.slug.localeCompare(a.slug));
}

async function write(path, contents) {
  const dest = join(dist, path);
  await mkdir(dirname(dest), { recursive: true });
  await writeFile(dest, contents);
}

const xml = value => String(value).replace(/[&<>"']/g, character => ({
  "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&apos;",
})[character]);

const urlFor = post => baseUrl + "/blog/" + post.slug + "/";

function feed(posts, direction) {
  const self = baseUrl + "/api/blog/feeds/" + direction + "/feed.xml";
  const latest = posts.map(post => Date.parse(post.date)).filter(Number.isFinite);
  const lastBuildDate = latest.length ? new Date(Math.max(...latest)).toUTCString() : new Date().toUTCString();
  return '<?xml version="1.0" encoding="UTF-8"?>\n' +
    '<rss xmlns:atom="http://www.w3.org/2005/Atom" version="2.0"><channel>' +
    "<title>" + xml(siteTitle) + "</title><description>" + xml(siteDescription) + "</description>" +
    "<link>" + baseUrl + "</link><lastBuildDate>" + lastBuildDate + "</lastBuildDate>" +
    '<atom:link href="' + self + '" rel="self" type="application/rss+xml"/>' +
    posts.map(post =>
      "<item><title>" + xml(post.title) + "</title><link>" + xml(urlFor(post)) + "</link>" +
      '<guid isPermaLink="false">' + xml(post.slug) + "</guid>" +
      (post.date ? "<pubDate>" + xml(post.date) + "</pubDate>" : "") + "</item>"
    ).join("") + "</channel></rss>\n";
}

async function prerender() {
  const posts = await loadPosts();
  await rm(dist, { recursive: true, force: true });
  await cp("static", dist, { recursive: true });
  const routes = [
    { path: [], file: "index.html", title: posts[0] ? posts[0].title + " - " + siteTitle : siteTitle, canonical: baseUrl + "/" },
    { path: ["about"], file: "about/index.html", title: siteTitle, canonical: baseUrl + "/about/" },
    { path: ["blog"], file: "blog/index.html", title: "Blog - " + siteTitle, canonical: baseUrl + "/blog/" },
    ...posts.map(post => ({
      path: ["blog", post.slug],
      file: "blog/" + post.slug + "/index.html",
      title: post.title + " - " + siteTitle,
      canonical: urlFor(post),
    })),
    { path: ["404.html"], file: "404.html", title: siteTitle, canonical: baseUrl + "/404.html" },
  ];
  for (const { file, ...page } of routes) {
    await write(file, render({ ...page, posts }));
  }

  // Emotion is only evaluated during the build. Its CSS, not its JS runtime,
  // is shipped to the browser. Dynamic spacer classes are collected as well.
  await write("styles.css", Object.values(cache.inserted).filter(value => typeof value === "string").join("\n"));
  await write("sitemap.xml", '<?xml version="1.0" encoding="utf-8"?>\n' +
    '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">' +
    routes.map(route => "<url><loc>" + xml(route.canonical) + "</loc></url>").join("") +
    "</urlset>\n");

  // Retain the former rescript-pages public JSON/RSS paths for old links and subscribers.
  for (const { summary, ...post } of posts) {
    await write("api/blog/items/" + post.filename + ".json", JSON.stringify(post));
    if (post.slug !== post.filename) {
      await write("api/blog/items/" + post.slug + ".json", JSON.stringify(post));
    }
  }
  for (const [direction, sorted] of [["desc", posts], ["asc", [...posts].reverse()]]) {
    const items = sorted.map(({ body, ...item }) => item);
    const totalCount = items.length;
    const directory = "api/blog/pages/" + direction + "/";
    await write(directory + "0.json", JSON.stringify({ hasPreviousPage: false, hasNextPage: false, totalCount, items }));
    const pages = Math.ceil(totalCount / pageSize);
    for (let i = 1; i <= pages; i++) {
      await write(directory + i + ".json", JSON.stringify({
        hasPreviousPage: i > 1, hasNextPage: i < pages, totalCount,
        items: items.slice((i - 1) * pageSize, i * pageSize),
      }));
    }
    await write("api/blog/feeds/" + direction + "/feed.xml", feed(sorted, direction));
  }
  console.log("Generated " + routes.length + " static pages in " + dist + "/.");
}

await prerender();
