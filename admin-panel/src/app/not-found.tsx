import Link from "next/link";

export default function AdminNotFound() {
  return (
    <div className="mx-auto flex max-w-xl flex-col items-center gap-4 px-4 py-20 text-center">
      <h1 className="text-2xl font-bold text-navy">Раздел не найден</h1>
      <p className="text-muted">Такой страницы в админке нет.</p>
      <Link
        href="/"
        className="rounded-lg bg-primary px-5 py-2.5 font-semibold text-white transition-colors hover:bg-primary-dark"
      >
        На главную
      </Link>
    </div>
  );
}
