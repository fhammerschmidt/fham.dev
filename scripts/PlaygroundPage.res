module Bun = {
  type options = {
    entrypoints: array<string>,
    outdir: string,
    target: string,
    format: string,
    minify: bool,
    naming: string,
  }
  type artifact = {path: string}
  type buildResult = {success: bool, outputs: array<artifact>}
  @val @scope("Bun") external build: options => promise<buildResult> = "build"
}

// Xote uses the constant `display: contents` attribute for fragment containers.
// Permit that exact style hash; executable inline scripts remain forbidden.
let render = (~embedded, ~legacy=false, ~autocomplete=false, ~script, ~stylesheet, ~worker) => {
  let canonical =
    "https://fham.dev" ++ (autocomplete ? PlaygroundLink.autocompletePath : "/playground/")
  let player =
    "https://fham.dev" ++ (
      autocomplete
        ? PlaygroundLink.autocompletePlayer->String.replaceAll("&", "&amp;")
        : "/playground/embed/"
    )
  let image = autocomplete
    ? "https://fham.dev/playground/autocomplete/card.png"
    : "https://fham.dev/playground/card.png"
  let title = autocomplete
    ? "ReScript autocomplete demo on fham.dev"
    : "ReScript Playground on fham.dev"
  let description = autocomplete
    ? "Try type-aware ReScript completions directly in your browser. Type after the pipe or select a suggested array function."
    : "Edit ReScript and see the JavaScript it compiles to, directly in your browser."
  let imageAlt = autocomplete
    ? "ReScript array pipe with compiler-powered completion suggestions"
    : "ReScript source and its compiled JavaScript in the playground"
  let card = if embedded || legacy {
    `<meta name="twitter:card" content="summary_large_image">`
  } else {
    `<meta name="twitter:card" content="player">
<meta name="twitter:player" content="${player}">
<meta name="twitter:player:width" content="480">
<meta name="twitter:player:height" content="480">`
  }
  let legacyMeta = legacy ? `<meta name="robots" content="noindex, nofollow">` : ""
  `<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>${title}</title>
${legacyMeta}
<meta name="description" content="${description}">
<meta property="og:type" content="website">
<meta property="og:title" content="${title}">
<meta property="og:description" content="${description}">
<meta property="og:url" content="${canonical}">
<meta property="og:image" content="${image}">
<meta property="og:image:width" content="480">
<meta property="og:image:height" content="480">
${card}
<meta name="twitter:title" content="${title}">
<meta name="twitter:description" content="${description}">
<meta name="twitter:image" content="${image}">
<meta name="twitter:image:alt" content="${imageAlt}">
<link rel="canonical" href="${canonical}">
<link rel="icon" href="/favicon.svg">
<meta http-equiv="Content-Security-Policy" content="default-src 'none'; script-src 'self' https://cdn.rescript-lang.org; worker-src blob:; style-src 'self'; style-src-attr 'unsafe-hashes' 'sha256-tcbDxjMo+xKqM21aCGYbs/QAJqB7yUXC06oPWDapBgc='; img-src 'self'; object-src 'none'; base-uri 'none'; form-action 'none'; frame-src 'none'">
<link rel="stylesheet" href="${stylesheet}">
</head>
<body${embedded ? " class=\"embedded\"" : ""}>
<div id="app" data-analysis-worker="${worker}"><noscript>Enable JavaScript to compile ReScript in your browser. <a href="${image}">View the example.</a></noscript></div>
<script src="${script}" defer></script>
</body>
</html>`
}

let build = async () => {
  let result = await Bun.build({
    entrypoints: [
      "src/playground/PlaygroundEmbed.res.mjs",
      "src/playground/AnalysisWorker.res.mjs",
    ],
    outdir: "dist/playground",
    target: "browser",
    format: "iife",
    minify: true,
    naming: "[name]-[hash].[ext]",
  })
  if !result.success {
    panic("Could not build the playground")
  }
  let artifact =
    result.outputs
    ->Array.find(output =>
      BuildFs.Path.basename(output.path, "")->String.startsWith("PlaygroundEmbed")
    )
    ->Option.getOrThrow
  let script = "/playground/" ++ BuildFs.Path.basename(artifact.path, "")
  let worker =
    result.outputs
    ->Array.find(output =>
      BuildFs.Path.basename(output.path, "")->String.startsWith("AnalysisWorker")
    )
    ->Option.getOrThrow
  // Embed only the trusted minified worker artifact, encoded as UTF-8 base64url.
  // This allows an opaque-origin iframe to start its own worker without allow-same-origin.
  let workerSource = BuildFs.readFile(worker.path)->PlaygroundLink.encode
  BuildFs.remove(worker.path, {recursive: false, force: false})
  let css = BuildFs.readFile("src/playground/embed.css")
  let name = Stylesheet.filename(css)
  BuildFs.writeFile("dist/playground/" ++ name, css)
  let stylesheet = "/playground/" ++ name
  BuildFs.mkdir("dist/playground/embed", {recursive: true})
  BuildFs.mkdir("dist/playground/preview", {recursive: true})
  BuildFs.mkdir("dist/playground/autocomplete", {recursive: true})
  BuildFs.writeFile(
    "dist/playground/autocomplete/index.html",
    render(~embedded=false, ~autocomplete=true, ~script, ~stylesheet, ~worker=workerSource),
  )
  BuildFs.writeFile(
    "dist/playground/preview/index.html",
    render(~embedded=false, ~legacy=true, ~script, ~stylesheet, ~worker=workerSource),
  )
  BuildFs.writeFile(
    "dist/playground/index.html",
    render(~embedded=false, ~script, ~stylesheet, ~worker=workerSource),
  )
  BuildFs.writeFile(
    "dist/playground/embed/index.html",
    render(~embedded=true, ~script, ~stylesheet, ~worker=workerSource),
  )
}
