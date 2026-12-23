@jsx.component
let make = (~class) =>
  <svg class viewBox="0 0 32 32" attrs=[("aria-hidden", "true")]>
    <path
      fill="currentColor" d="M14 7h-3a5 5 0 0 0-5 5v2H3v4h3v7h4v-7h4v-4h-4v-2a1 1 0 0 1 1-1h3z"
    />
    <path
      attrs=[("data-pipe-shaft", "")]
      d="M17 16h10"
      fill="none"
      stroke="currentColor"
      strokeWidth="3.5"
      strokeLinecap="round"
      strokeLinejoin="round"
    />
    <path
      attrs=[("data-pipe-head", "")]
      d="M22 11l5 5-5 5"
      fill="none"
      stroke="currentColor"
      strokeWidth="3.5"
      strokeLinecap="round"
      strokeLinejoin="round"
    />
  </svg>
