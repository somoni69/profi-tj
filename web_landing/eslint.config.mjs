import coreWebVitals from "eslint-config-next/core-web-vitals";
import nextTypescript from "eslint-config-next/typescript";

/**
 * Линт Next-приложения (Next 16, eslint 10).
 *
 * Начиная с Next 16 пакет eslint-config-next отдаёт нативные flat-конфиги,
 * поэтому FlatCompat из @eslint/eslintrc больше не нужен: мост для eslintrc-стиля
 * из пакета удалён, и FlatCompat на нём ломается.
 *
 * Состав прежний: next/core-web-vitals (база Next + правила производительности)
 * и next/typescript (слой typescript-eslint).
 */
const eslintConfig = [
  ...coreWebVitals,
  ...nextTypescript,
  {
    ignores: [
      "node_modules/**",
      ".next/**",
      "out/**",
      "build/**",
      "coverage/**",
      "next-env.d.ts",
    ],
  },
];

export default eslintConfig;
