import Image from "next/image";

export default function Logo({
  variant = "light",
  className = "h-9 w-auto",
}: {
  variant?: "light" | "dark";
  className?: string;
}) {
  return (
    <Image
      src={variant === "dark" ? "/brand/profi_tj_logo_dark.svg" : "/brand/profi_tj_logo_light.svg"}
      alt="Profi TJ"
      width={1102}
      height={386}
      className={className}
      unoptimized
      // Тёмный логотип стоит в подвале: заранее грузим только тот, что в шапке.
      priority={variant === "light"}
    />
  );
}