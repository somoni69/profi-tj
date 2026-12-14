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
      // Пороги на ~2 п.п. ниже базы 14.12.2026 (statements 91.8, lines 93.2,
      // branches 82.8, functions 87.6): регрессию ловим, округления — нет.
      thresholds: { lines: 91, statements: 90, branches: 80, functions: 85 },
    },
  },
});