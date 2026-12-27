import CityLink from "@/components/CityLink";
import { INK, LINE, RED } from "./Spot";
import { Bathroom, KidsRoom, Kitchen, LivingRoom, RepairRoom, WindowRoom } from "./rooms";

function Mountains() {
  return (
    <svg
      viewBox="0 0 1600 420"
      preserveAspectRatio="xMidYMin slice"
      aria-hidden="true"
      className="absolute inset-x-0 top-0 h-[18rem] w-full sm:h-[34rem]"
    >
      <path d="M0 210L130 120L210 170L360 40L470 140L560 90L720 200L860 70L960 150L1090 20L1230 150L1330 90L1460 180L1600 100V420H0Z" fill="#cbd4dc" />
      <path d="M360 40L306 87L334 98L352 84L376 108L398 92L416 91ZM860 70L812 115L838 124L858 108L880 122L916 115ZM1090 20L1032 78L1060 92L1084 70L1112 96L1130 78L1152 78ZM130 120L98 142L122 150L138 140L166 142ZM1600 100L1552 128L1580 136L1600 126Z" fill="#fff" />
      <path d="M0 290L180 190L330 280L500 180L680 290L850 210L1010 290L1190 180L1370 280L1600 190V420H0Z" fill="#b4c0ca" />
    </svg>
  );
}

function Roof() {
  return (
    <svg viewBox="0 0 1260 96" {...LINE} className="relative block h-auto w-full max-sm:hidden">
      <path d="M96 94V30M70 40H122M78 54H114M96 30V22" />
      <path d="M1010 94V66M986 34Q984 66 1018 68Q1030 62 1034 50Z" fill="#fff" />
      <path d="M1012 52L1032 34" />
      <path d="M1092 94V62M1068 30Q1066 62 1100 64Q1112 58 1116 46Z" fill="#fff" />
      <path d="M1094 48L1114 30" />
      <rect x="200" y="40" width="120" height="42" rx="12" fill="#fff" />
      <path d="M218 82V94M302 82V94M236 40V82M284 40V82" />
      {/* Бельё сушится на крыше */}
      <path d="M470 94V28M820 94V28M470 34Q645 56 820 34" />
      <path d="M510 39L548 43L545 84L508 80ZM640 45H676V74H640ZM744 42L782 38L786 80L748 84Z" fill="#fff" />
      <path d="M574 45L588 46L592 54L602 46L616 46L624 60L614 64L612 86H580L578 64L568 60Z" fill="#c3cad1" />
      <path d="M0 94H1260" strokeWidth="5" />
    </svg>
  );
}

function Tapchan() {
  return (
    <svg viewBox="0 0 300 150" {...LINE} className="h-full w-full overflow-visible">
      <path d="M20 146V46M280 146V46M20 60H70M230 60H280M20 78H70M230 78H280M36 60V92M52 60V92M248 60V92M264 60V92" />
      <rect x="10" y="96" width="280" height="16" fill="#fff" />
      <rect x="26" y="82" width="248" height="14" rx="6" fill="#9aa2ab" />
      <path d="M100 82H200" strokeWidth="7" />
      <path d="M128 76Q124 52 146 52Q168 52 164 76Z" fill="#fff" />
      <path d="M164 62Q174 64 178 54M128 60Q116 60 119 73M146 52V47" />
      <path d="M182 66H200Q199 77 191 77Q183 77 182 66ZM98 66H116Q115 77 107 77Q99 77 98 66Z" fill="#fff" />
    </svg>
  );
}

function Tree() {
  return (
    <svg viewBox="0 0 200 330" {...LINE} className="h-full w-full overflow-visible">
      <path d="M92 328Q98 250 92 190M112 328Q108 250 116 190M96 226L66 188M112 214L144 176" strokeWidth="4" />
      <path d="M94 328Q100 250 94 190H114Q106 250 110 328Z" fill="#8f979f" stroke="none" />
      <path d="M54 196Q14 190 22 152Q-4 128 20 98Q18 58 58 56Q74 16 112 28Q152 18 160 58Q196 72 182 110Q204 142 170 162Q168 200 128 194Q92 214 54 196Z" fill="#dfe5ea" />
      <path d="M60 110Q70 98 82 110M112 78Q124 66 136 78M118 140Q130 128 142 140M66 158Q76 148 86 158" />
    </svg>
  );
}

function LearnerCar({ citySlug }: { citySlug?: string }) {
  return (
    <CityLink
      slug="avtoinstruktory"
      citySlug={citySlug}
      title="Автоинструкторы"
      aria-label="Учусь водить: автоинструкторы"
      className="spot absolute bottom-6 right-6 block h-[7.5rem] w-60 rounded-lg sm:right-16"
    >
      <svg viewBox="0 0 240 120" {...LINE} className="spot-thing h-full w-full overflow-visible">
        <path d="M12 98V76Q12 64 26 62L56 58L82 30Q86 26 94 26H154Q162 26 168 32L190 58L214 62Q228 66 228 80V98Z" fill={RED} />
        <path d="M74 56L94 36H116V56ZM126 36H152Q158 36 162 41L174 56H126Z" fill="#fff" />
        <path d="M121 58V96M130 70H142M218 78H226" />
        <circle cx="58" cy="98" r="18" fill={INK} />
        <circle cx="58" cy="98" r="7" fill="#fff" />
        <circle cx="184" cy="98" r="18" fill={INK} />
        <circle cx="184" cy="98" r="7" fill="#fff" />
        <path d="M124 -10L142 24H106Z" fill="#fff" />
        <text x="124" y="20" textAnchor="middle" fontSize="19" fontWeight="800" fill={INK} stroke="none" fontFamily="var(--font-sans)">
          У
        </text>
      </svg>
      <span className="spot-label" style={{ left: "-6%", top: "-4%" }}>
        Учусь водить
      </span>
    </CityLink>
  );
}

/**
 * Дом в разрезе — навигация по услугам. Всё серое, красное только то, что
 * сломалось: на это и нажимают. На телефоне комнаты листаются вбок, край
 * следующей всегда виден.
 */
export default function House({ citySlug }: { citySlug?: string }) {
  return (
    <div className="relative isolate">
      <div className="absolute inset-0 -z-10 overflow-hidden bg-[linear-gradient(transparent_12rem,#b4c0ca_12rem)] sm:bg-[linear-gradient(transparent_28rem,#b4c0ca_28rem)]">
        <Mountains />
      </div>
      <div className="mx-auto max-w-7xl pt-10 sm:px-6">
        <Roof />
        <div className="flex snap-x snap-mandatory scroll-px-4 gap-2 overflow-x-auto border-navy bg-navy px-4 py-2 [scrollbar-width:none] max-sm:*:w-[84%] max-sm:*:shrink-0 max-sm:*:snap-start sm:grid sm:grid-cols-2 sm:overflow-visible sm:border-8 sm:border-b-0 sm:p-0 lg:grid-cols-3">
          <Bathroom citySlug={citySlug} />
          <LivingRoom citySlug={citySlug} />
          <KidsRoom citySlug={citySlug} />
          <RepairRoom citySlug={citySlug} />
          <Kitchen citySlug={citySlug} />
          <WindowRoom citySlug={citySlug} />
        </div>
      </div>
      <div className="border-t-[3px] border-navy bg-[#d5dbe1]">
        <div className="relative mx-auto h-44 max-w-7xl">
          <div className="absolute bottom-6 left-8 h-[9.25rem] w-24 max-lg:hidden">
            <Tree />
          </div>
          <div className="absolute bottom-6 left-6 h-32 w-64 max-md:hidden lg:left-44">
            <Tapchan />
          </div>
          <LearnerCar citySlug={citySlug} />
        </div>
      </div>
    </div>
  );
}
