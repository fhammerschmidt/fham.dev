import { resolve, sep } from "node:path";

const root = resolve("dist");
const server = Bun.serve({
  hostname: "127.0.0.1",
  port: Number(process.env.PORT ?? 3000),
  async fetch(request) {
    let pathname;
    try {
      pathname = decodeURIComponent(new URL(request.url).pathname);
    } catch {
      return new Response("Bad request", { status: 400 });
    }
    const path = resolve(root, "." + pathname);
    if (path !== root && !path.startsWith(root + sep)) {
      return new Response("Bad request", { status: 400 });
    }
    const candidates = [path, resolve(path, "index.html")];
    for (const candidate of candidates) {
      const file = Bun.file(candidate);
      if (await file.exists()) return new Response(file);
    }
    return new Response(Bun.file(resolve(root, "404.html")), { status: 404 });
  },
});
console.log("Preview: " + server.url);
