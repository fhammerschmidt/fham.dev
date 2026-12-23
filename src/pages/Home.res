@jsx.component
let make = (~posts: array<Content.post>) =>
  switch posts[0] {
  | Some(post) => <Post post />
  | None => View.fragment([])
  }
