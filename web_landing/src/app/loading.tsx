export default function Loading() {
  return (
    <div className="mx-auto max-w-6xl animate-pulse px-4 py-10 sm:px-6">
      <div className="h-8 w-2/3 rounded-lg bg-slate-200" />
      <div className="mt-4 h-4 w-1/2 rounded bg-slate-200" />
      <div className="mt-8 grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
        {Array.from({ length: 6 }).map((_, index) => (
          <div key={index} className="h-40 rounded-xl bg-slate-200" />
        ))}
      </div>
    </div>
  );
}