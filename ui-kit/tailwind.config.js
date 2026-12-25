/** Design tokens measured from the reference art. DESIGN_SPEC.md explains each one. */
export default {
  content: ['./index.html', './src/**/*.{ts,tsx}'],
  theme: {
    extend: {
      colors: {
        leaf: { gloss: '#bdf56a', light: '#7fe03e', DEFAULT: '#43b51f', deep: '#1f8a12', shade: '#0e5a0a' },
        royal: { light: '#d24be0', DEFAULT: '#a42bb4', deep: '#6d1a93', shade: '#41106a', night: '#2a0d4a' },
        gold: { shine: '#fff3b0', light: '#ffd95e', DEFAULT: '#f0a92a', deep: '#c0701a', shade: '#7a3a0c' },
        cream: { light: '#fff1d8', DEFAULT: '#f6ddb6', deep: '#e6bd8a', edge: '#b4734c' },
        ruby: { light: '#ff7a5c', DEFAULT: '#e23f35', deep: '#9c1220' },
        ink: { DEFAULT: '#4a1526', soft: '#7a4034' },
        board: { DEFAULT: '#2b1c4e', deep: '#1c1138', line: '#5a4a92', rim: '#f0bcc4' },
        sky: { DEFAULT: '#5452c0', haze: '#d9a6ee' },
      },
      fontFamily: { game: ['"Alegreya Sans SC Game"', '"Alegreya Sans"', '"Trebuchet MS"', 'sans-serif'] },
      borderRadius: { card: '18px', panel: '30px' },
      boxShadow: {
        lift: '0 6px 10px rgba(30,6,50,.45)',
        bevel: 'inset 0 2px 1px rgba(255,255,255,.65), inset 0 -4px 5px rgba(60,10,60,.35)',
        card: 'inset 0 2px 0 rgba(255,255,255,.9), inset 0 -3px 6px rgba(176,104,56,.38), 0 0 0 1.5px #fdf0d6, 0 0 0 2.8px #d9a878, 0 4px 6px rgba(96,44,20,.38)',
      },
    },
  },
}
