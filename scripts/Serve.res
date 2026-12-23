open BuildFs

module Bun = {
  type file
  type request
  type response
  type server
  type url
  type options = {status: int}
  type serverOptions = {
    hostname: string,
    port: int,
    fetch: request => promise<response>,
  }

  @val @scope("Bun") external file: string => file = "file"
  @send external exists: file => promise<bool> = "exists"
  @get external requestUrl: request => string = "url"
  @get external serverUrl: server => url = "url"
  @get external pathname: url => string = "pathname"
  @get external href: url => string = "href"
  @new external url: string => url = "URL"
  @val external decodeURIComponent: string => string = "decodeURIComponent"
  @new external response: file => response = "Response"
  @new external responseWithStatus: (file, options) => response = "Response"
  @new external textResponse: (string, options) => response = "Response"
  @val @scope("Bun") external serve: serverOptions => server = "serve"
  @val @scope("process") external env: dict<string> = "env"
}

let root = Path.resolve("dist")

let fetch = async request => {
  let pathname = try {
    Some(request->Bun.requestUrl->Bun.url->Bun.pathname->Bun.decodeURIComponent)
  } catch {
  | _ => None
  }
  let badRequest = () => Bun.textResponse("Bad request", {status: 400})
  switch pathname {
  | None => badRequest()
  | Some(pathname) =>
    let path = Path.resolveFrom(root, "." ++ pathname)
    if path != root && !(path->String.startsWith(root ++ Path.sep)) {
      badRequest()
    } else {
      let file = Bun.file(path)
      let index = Bun.file(Path.resolveFrom(path, "index.html"))
      if await file->Bun.exists {
        Bun.response(file)
      } else if await index->Bun.exists {
        Bun.response(index)
      } else {
        Bun.responseWithStatus(Bun.file(Path.resolveFrom(root, "404.html")), {status: 404})
      }
    }
  }
}

let server = Bun.serve({
  hostname: "127.0.0.1",
  port: Bun.env
  ->Dict.get("PORT")
  ->Option.flatMap(value => Int.fromString(value))
  ->Option.getOr(3000),
  fetch,
})
Console.log("Preview: " ++ server->Bun.serverUrl->Bun.href)
