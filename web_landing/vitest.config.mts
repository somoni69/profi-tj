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
      exclude: [
        "**/__tests__/**",
        "**/*.test.{ts,tsx}",
        "**/*.spec.{ts,tsx}",
        "src/test/**",
      ],
      // include по всему src (W1, 15.12.2026): знаменатель честный, поэтому
      // база ниже прежней «только импортированное» (statements 80.44, lines 81.55,
      // branches 71.65, functions 70.61; просадка — page/layout без рендер-тестов).
      // Пороги на ~3 п.п. ниже измеренного: регрессию ловим, округления — нет.
      thresholds: { lines: 78, statements: 77, branches: 68, functions: 67 },
    },
  },
});