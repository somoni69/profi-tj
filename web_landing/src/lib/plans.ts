/** Пакеты откликов для мастеров. Те же цены отдаёт GET /api/v1/plans (config/profi.php). */
export const MASTER_PLANS = [
  { code: "usto", name: "Усто", responses: 10, price: 100 },
  { code: "usto_plus", name: "Усто+", responses: 15, price: 150 },
  { code: "usto_pro", name: "Усто Про", responses: 30, price: 250 },
] as const;
