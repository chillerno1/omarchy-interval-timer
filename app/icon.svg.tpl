<svg xmlns="http://www.w3.org/2000/svg" width="512" height="512" viewBox="0 0 512 512">
  <title>Interval Timer</title>
  <desc>A stopwatch seen from the front: a dark case with its button on top, a pale face, the time that is left as a wedge in the main color and the hand in the highlight, each piece with a hard shadow.</desc>
  <defs>
    <linearGradient id="main" x1="0" y1="0" x2="1" y2="1">
      <stop stop-color="{{ icon_main }}"/>
      <stop offset="1" stop-color="{{ icon_main_end }}"/>
    </linearGradient>
  </defs>
  <g transform="translate(256 256) scale(1.2) translate(-256 -256)">
    <!-- The buttons, behind the case. -->
    <rect x="236" y="96" width="40" height="44" fill="{{ icon_edge }}"/>
    <rect x="212" y="68" width="88" height="40" rx="12" fill="{{ icon_shadow }}" transform="translate(0 6)"/>
    <rect x="212" y="68" width="88" height="40" rx="12" fill="{{ icon_mark }}"/>
    <rect x="370" y="140" width="52" height="34" rx="10" fill="{{ icon_edge }}" transform="rotate(45 396 157)"/>
    <!-- The case; one hard shadow, as Hype's slides. -->
    <circle cx="256" cy="284" r="156" fill="{{ icon_shadow }}" transform="translate(0 8)"/>
    <circle cx="256" cy="284" r="156" fill="{{ icon_body }}" stroke="{{ icon_edge }}" stroke-width="3"/>
    <circle cx="256" cy="284" r="122" fill="{{ icon_paper }}"/>
    <!-- What is left. -->
    <path d="M256 284V178A106 106 0 1 1 150 284Z" fill="url(#main)"/>
    <!-- The hand. -->
    <path d="M256 284H172" stroke="{{ icon_shadow }}" stroke-width="18" stroke-linecap="round" transform="translate(0 6)"/>
    <path d="M256 284H172" stroke="{{ icon_mark }}" stroke-width="18" stroke-linecap="round"/>
    <circle cx="256" cy="284" r="20" fill="{{ icon_body }}"/>
  </g>
</svg>
