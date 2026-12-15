import { defineConfig } from "vitest/config";
import react from "@vitejs/plugin-react";
import tsconfigPaths from "vite-tsconfig-paths";

export default defineConfig({
  plugins: [tsconfigPaths(), react()],
  test: {
    environment: "jsdom",
    setupFiles: ["./src/test/setup.ts"],
    include: ["src/**/*.test.{ts,tsx}"],
    css: false,
    restoreMocks: true,
    unstubEnvs: true,
    coverage: {
      include: ["src/**/*.{ts,tsx}"],
      exclude: ["src/**/*.test.{ts,tsx}", "src/test/**"],
      // Пороги на ~3 п.п. ниже базы 15.12.2026 при coverage на весь src
      // (statements 38.2, lines 39.06, branches 27.03, functions 25.14):
      // регрессию ловим, округления — нет.
      thresholds: { lines: 36, statements: 35, branches: 24, functions: 22 },
    },
  },
});
