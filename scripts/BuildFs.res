module Path = {
  @module("node:path") external join: (string, string) => string = "join"
  @module("node:path") external basename: (string, string) => string = "basename"
  @module("node:path") external dirname: string => string = "dirname"
  @module("node:path") external resolve: string => string = "resolve"
  @module("node:path") external resolveFrom: (string, string) => string = "resolve"
  @module("node:path") external sep: string = "sep"
}

type dirent
type direntOptions = {withFileTypes: bool}
@module("node:fs") external readdir: string => array<string> = "readdirSync"
@module("node:fs")
external readdirWithTypes: (string, direntOptions) => array<dirent> = "readdirSync"
@get external name: dirent => string = "name"
@send external isFile: dirent => bool = "isFile"
let entries = dir => readdirWithTypes(dir, {withFileTypes: true})

type stats
@module("node:fs") external stat: string => stats = "statSync"
@send external isDirectory: stats => bool = "isDirectory"
@send external statIsFile: stats => bool = "isFile"

@module("node:fs") external readFile: (string, @as("utf8") _) => string = "readFileSync"
@module("node:fs") external writeFile: (string, string) => unit = "writeFileSync"

type recursive = {recursive: bool}
@module("node:fs") external mkdir: (string, recursive) => unit = "mkdirSync"
@module("node:fs") external copy: (string, string, recursive) => unit = "cpSync"
type removeOptions = {recursive: bool, force: bool}
@module("node:fs") external remove: (string, removeOptions) => unit = "rmSync"
