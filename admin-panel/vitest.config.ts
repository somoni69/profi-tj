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
      // Пороги на ~3 п.п. ниже базы 14.12.2026 (statements 73.9, lines 78.6,
      // branches 63.3, functions 58.3): регрессию ловим, округления — нет.
      thresholds: { lines: 75, statements: 70, branches: 60, functions: 55 },
    },
  },
});
