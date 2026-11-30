import { DeskShell } from "@/components/shell";
import type { ReactNode } from "react";

export default function DeskLayout({ children }: { children: ReactNode }) {
  return <DeskShell>{children}</DeskShell>;
}
