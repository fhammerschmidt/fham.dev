@val @scope(("Bun", "CryptoHasher"))
external sha256: (@as("sha256") _, string, @as("hex") _) => string = "hash"

let filename = css => "styles-" ++ sha256(css) ++ ".css"
