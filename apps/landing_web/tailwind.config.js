/** @type {import('tailwindcss').Config} */
export default {
  darkMode: 'class',
  content: ['./index.html', './src/**/*.{js,ts,jsx,tsx}'],
  theme: {
    extend: {
      fontFamily: {
        hand: ['"Itim"', '"Mali"', '"Quicksand"', 'ui-rounded', 'system-ui', 'sans-serif'],
        sans: ['"Quicksand"', '"Plus Jakarta Sans"', 'system-ui', 'sans-serif'],
      },
      colors: {
        ink: '#1b1b1b',
        cream: '#fcfbf7',
        warmSand: '#f6f2e8',
        stickerHalo: '#fff4dc',
        ruri: {
          mint: '#c9f2e3',
          mintSoft: '#e7f9f4',
          teal: '#289d8f',
          tealDeep: '#1f7f74',
          peach: '#ffc8ad',
          coral: '#ff9f45',
          butter: '#ffe680',
          sun: '#ffd93b',
          pink: '#ffc0d6',
          sky: '#a8dcff',
          leaf: '#c9f2b8',
          lavender: '#dcd3ff',
          night: '#131722',
          nightCard: '#1d2335',
          nightDeep: '#0d1018',
        },
      },
      keyframes: {
        floatSlow: {
          '0%, 100%': { transform: 'translateY(0px) rotate(-2deg)' },
          '50%': { transform: 'translateY(-8px) rotate(2deg)' },
        },
        bobGentle: {
          '0%, 100%': { transform: 'translateY(0px)' },
          '50%': { transform: 'translateY(-6px)' },
        },
        wiggle: {
          '0%, 100%': { transform: 'rotate(-3deg)' },
          '50%': { transform: 'rotate(3deg)' },
        },
        twinkle: {
          '0%, 100%': { opacity: '0.35', transform: 'scale(0.9)' },
          '50%': { opacity: '1', transform: 'scale(1.12)' },
        },
      },
      animation: {
        'float-slow': 'floatSlow 4.5s ease-in-out infinite',
        'bob-gentle': 'bobGentle 3.2s ease-in-out infinite',
        wiggle: 'wiggle 2.8s ease-in-out infinite',
        twinkle: 'twinkle 2.6s ease-in-out infinite',
      },
    },
  },
  plugins: [],
};
