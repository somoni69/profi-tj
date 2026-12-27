import { INK, RED, Room, Spot, WATER } from "./Spot";

interface RoomProps {
  /** Без города вещи ведут в выбранный в шапке. */
  citySlug?: string;
}

export function Bathroom({ citySlug }: RoomProps) {
  return (
    <Room
      wall="#ffffff"
      scene={
        <>
          <path
            d="M42 0V262M84 0V262M126 0V262M168 0V262M210 0V262M252 0V262M294 0V262M336 0V262M378 0V262M0 42H420M0 84H420M0 126H420M0 168H420M0 210H420M0 252H420"
            stroke="#e6e9ec"
            strokeWidth="2"
          />
          <path d="M0 262H420" />
          <rect x="66" y="34" width="108" height="92" rx="12" fill="#eef2f5" />
          <path d="M84 72L108 48M84 92L122 54" stroke="#c3cad1" />
          <rect x="58" y="178" width="124" height="84" fill="#fff" />
          <path d="M120 180V262M108 214V226M132 214V226" />
          <path d="M44 158H196V166Q196 182 180 182H60Q44 182 44 166Z" fill="#fff" />
          <path d="M320 140V204M350 140V166H372V204" stroke="#8f979f" strokeWidth="5" />
          <path d="M226 204H410V212Q410 250 372 250H264Q226 250 226 212Z" fill="#fff" />
          <path d="M254 250L248 262M384 250L390 262" />
          <path d="M250 202Q246 186 262 184Q262 170 275 170Q288 170 288 183Q286 190 292 190Q300 190 304 184Q308 202 292 203Z" fill="#dfe3e7" />
          <circle cx="277" cy="179" r="1.5" fill={INK} />
          <path d="M262 182L252 180L261 176Z" fill={INK} strokeWidth="2" />
          <ellipse cx="178" cy="276" rx="66" ry="9" fill={WATER} stroke="none" />
        </>
      }
    >
      <Spot
        slug="zamena-smesiteley-i-trub"
        citySlug={citySlug}
        label="Кран течёт"
        service="Замена смесителей и труб"
        box={[92, 98, 90, 172]}
        at={[176, 96]}
      >
        <path d="M118 158V126Q118 112 132 112H146Q160 112 160 126V132" strokeWidth="17" strokeLinecap="butt" />
        <path d="M118 157V126Q118 112 132 112H146Q160 112 160 126V130.500" stroke={RED} strokeWidth="11" strokeLinecap="butt" />
        <path d="M104 104H132" strokeWidth="11" />
        <path d="M104 104H132" stroke={RED} strokeWidth="5" />
        <path d="M118 104V112" strokeWidth="4" />
        <path className="drip" d="M160 138Q153 148 160 152Q167 148 160 138Z" fill={WATER} strokeWidth="2" />
        <path d="M174 182V228Q174 236 178 240V268" stroke={WATER} strokeWidth="7" />
      </Spot>
      <Spot
        slug="ustanovka-vodonagrevateley"
        citySlug={citySlug}
        label="Нет горячей воды"
        service="Установка водонагревателей"
        box={[296, 22, 80, 122]}
        at={[408, 144]}
        end
      >
        <rect x="300" y="26" width="72" height="114" rx="30" fill={RED} />
        <circle cx="336" cy="106" r="13" fill="#fff" />
        <path d="M336 106L329 99" />
        <path d="M316 48V76" stroke="#fff" strokeWidth="5" opacity=".55" />
      </Spot>
    </Room>
  );
}

export function LivingRoom({ citySlug }: RoomProps) {
  return (
    <Room
      wall="#eceff2"
      scene={
        <>
          <path d="M0 262H420" />
          <rect x="186" y="26" width="98" height="126" fill="#fff" />
          <rect x="196" y="36" width="78" height="106" fill="#d3d8de" strokeWidth="2" />
          <path d="M235 42L268 89L235 136L202 89Z" fill="#fff" strokeWidth="2" />
          <path d="M235 60L255 89L235 118L215 89Z" fill="#9aa2ab" strokeWidth="2" />
          <path d="M235 76L244 89L235 102L226 89Z" fill="#fff" strokeWidth="2" />
          <path d="M190 152V160M200 152V160M210 152V160M220 152V160M230 152V160M240 152V160M250 152V160M260 152V160M270 152V160M280 152V160" strokeWidth="2" />
          <rect x="300" y="204" width="110" height="58" fill="#fff" />
          <path d="M355 204V262M344 230V238M366 230V238" />
          {/* Дастархан: низкий столик, чайник, пиалы и нон */}
          <rect x="24" y="238" width="252" height="24" rx="10" fill="#fff" />
          <path d="M36 250L48 242L60 250L48 258ZM72 250L84 242L96 250L84 258ZM108 250L120 242L132 250L120 258ZM144 250L156 242L168 250L156 258ZM180 250L192 242L204 250L192 258ZM216 250L228 242L240 250L228 258Z" fill="#9aa2ab" strokeWidth="2" />
          <rect x="26" y="206" width="38" height="32" rx="14" fill="#c3cad1" />
          <path d="M92 208H238" strokeWidth="9" />
          <path d="M104 212V238M226 212V238" strokeWidth="5" />
          <path d="M112 202Q108 176 130 176Q152 176 148 202Z" fill="#fff" />
          <path d="M148 186Q158 188 162 178M112 184Q100 184 103 198M130 176V171" />
          <path d="M168 192H188Q187 203 178 203Q169 203 168 192ZM196 192H216Q215 203 206 203Q197 203 196 192Z" fill="#fff" strokeWidth="2.500" />
        </>
      }
    >
      <Spot
        slug="konditsionery"
        citySlug={citySlug}
        label="Не холодит"
        service="Кондиционеры"
        box={[24, 28, 144, 88]}
        at={[48, 104]}
      >
        <rect x="28" y="32" width="136" height="48" rx="11" fill={RED} />
        <path d="M44 66H148" />
        <circle cx="147" cy="48" r="3.500" fill="#fff" stroke="none" />
        <path className="puff" d="M56 90Q50 96 56 102M96 90Q90 96 96 102M136 90Q130 96 136 102" stroke="#8f979f" />
      </Spot>
      <Spot
        slug="televizory-i-melkaya-tehnika"
        citySlug={citySlug}
        label="Нет картинки"
        service="Телевизоры и мелкая техника"
        box={[298, 116, 114, 90]}
        at={[410, 84]}
        end
      >
        <rect x="302" y="120" width="106" height="70" rx="7" fill={RED} />
        <rect x="311" y="129" width="88" height="52" rx="2" fill="#fff" />
        <path className="noise" d="M317 142H336L342 136L350 150L356 142H393M317 156H352L358 150L366 164L372 156H393M317 170H330L336 164L344 176L350 170H393" strokeWidth="2" />
        <path d="M340 190V202M370 190V202" />
      </Spot>
    </Room>
  );
}

export function Kitchen({ citySlug }: RoomProps) {
  return (
    <Room
      wall="#ffffff"
      scene={
        <>
          <path d="M0 262H420" />
          <rect x="146" y="24" width="140" height="66" fill="#eceff2" />
          <path d="M216 24V90M206 72V80M226 72V80" />
          <path d="M306 24H380V52L398 84H288L306 52Z" fill="#c3cad1" />
          <rect x="294" y="166" width="100" height="96" fill="#fff" />
          <rect x="308" y="198" width="72" height="46" rx="4" fill="#5d646c" />
          <path d="M308 182H308.100M326 182H326.100M362 182H362.100M380 182H380.100" strokeWidth="7" />
          {/* Казан */}
          <path d="M300 128H388Q386 158 344 158Q302 158 300 128Z" fill={INK} />
          <path d="M308 126Q312 110 344 110Q376 110 380 126Z" fill="#9aa2ab" />
          <path d="M344 110V104M292 132H300M388 132H396" strokeWidth="5" />
          <path className="puff" d="M328 98Q322 92 328 86M358 98Q352 92 358 86" stroke="#9aa2ab" />
          <path d="M140 160H406" strokeWidth="11" />
          <path d="M140 160H406" stroke="#dfe3e7" strokeWidth="5" />
          <rect x="258" y="166" width="36" height="96" fill="#eceff2" />
          <ellipse cx="84" cy="278" rx="64" ry="8" fill={WATER} stroke="none" />
        </>
      }
    >
      <Spot
        slug="holodilniki"
        citySlug={citySlug}
        label="Не морозит"
        service="Холодильники"
        box={[32, 58, 94, 208]}
        at={[36, 28]}
      >
        <rect x="36" y="62" width="86" height="198" rx="9" fill={RED} />
        <path d="M36 126H122" />
        <path d="M108 86V110M108 142V184" stroke="#fff" strokeWidth="5" />
        <path d="M50 260V266M108 260V266" strokeWidth="5" />
        <path className="drip" d="M62 262Q56 270 62 274Q68 270 62 262Z" fill={WATER} strokeWidth="2" />
      </Spot>
      <Spot
        slug="stiralnye-mashiny"
        citySlug={citySlug}
        label="Не отжимает"
        service="Стиральные машины"
        box={[144, 164, 114, 102]}
        at={[142, 126]}
      >
        <g className="shake">
          <rect x="150" y="168" width="102" height="94" rx="6" fill="#fff" />
          <path d="M150 190H252M162 179H186" />
          <circle cx="236" cy="179" r="4.500" fill={INK} stroke="none" />
          <circle cx="201" cy="226" r="29" fill={RED} />
          <circle cx="201" cy="226" r="18" fill="#fff" />
          <path d="M184 228Q192 220 201 228T218 228Q217 243 201 243Q186 243 184 228Z" fill={WATER} strokeWidth="2" />
        </g>
      </Spot>
    </Room>
  );
}

export function KidsRoom({ citySlug }: RoomProps) {
  return (
    <Room
      wall="#eceff2"
      scene={
        <>
          <path d="M0 262H420" />
          <rect x="304" y="150" width="96" height="112" fill="#fff" />
          <path d="M304 206H400" />
          <path d="M314 206V170H324V206M324 206V162H336V206M336 206V174H345V206M352 205L364 168L373 171L362 206" fill="#c3cad1" />
          <path d="M314 262V222H328V262M328 262V228H338V262M338 262V218H352V262" fill="#9aa2ab" />
          {/* Ученик, у которого не сходится ответ */}
          <path d="M104 262V222Q104 196 132 194H156Q184 196 184 222V262" fill="#fff" />
          <circle cx="144" cy="168" r="30" fill="#fff" />
          <path d="M114 166Q108 132 144 134Q182 132 174 168Q166 150 144 152Q124 152 114 166Z" fill={INK} />
          <path d="M134 171V174M156 171V174" strokeWidth="5" />
          <path d="M138 187Q145 182 152 187M127 164L137 162M153 161L163 164" strokeWidth="2.500" />
          <path d="M184 226L194 210Q190 194 174 184" strokeWidth="13" />
          <path d="M184 226L194 210Q190 194 174 184" stroke="#fff" strokeWidth="7" />
          <path d="M44 224H290" strokeWidth="11" />
          <path d="M44 224H290" stroke="#c3cad1" strokeWidth="5" />
          <path d="M60 230V262M274 230V262" strokeWidth="5" />
          <path d="M100 216L142 212L146 216H100Z" fill="#fff" />
          <path d="M240 218H270M255 218V186L238 164" />
          <path d="M224 172L238 150L258 164L236 182Z" fill="#fff" />
        </>
      }
    >
      <Spot
        slug="matematika"
        citySlug={citySlug}
        label="Алгебра не идёт"
        service="Репетитор по математике"
        box={[26, 26, 192, 96]}
        at={[72, 108]}
      >
        <rect x="30" y="30" width="184" height="86" rx="5" fill={RED} />
        <g fill="#fff" stroke="none" fontFamily="var(--font-sans)" fontWeight="700">
          <text x="48" y="64" fontSize="27">2x + 5 = 11</text>
          <text x="48" y="97" fontSize="27">x = ?</text>
        </g>
      </Spot>
      <Spot
        slug="angliyskiy-yazyk"
        citySlug={citySlug}
        label="Знает только hello"
        service="Репетитор по английскому языку"
        box={[320, 74, 66, 80]}
        at={[410, 42]}
        end
      >
        <circle cx="352" cy="110" r="29" fill={RED} />
        <path d="M352 81Q334 110 352 139M352 81Q370 110 352 139M324 104H380M328 122H376" stroke="#fff" strokeWidth="2.500" />
        <path d="M352 139V149M336 149H368M378 88Q396 122 362 141" />
      </Spot>
    </Room>
  );
}

export function RepairRoom({ citySlug }: RoomProps) {
  return (
    <Room
      wall="#ffffff"
      scene={
        <>
          <path d="M0 262H420" />
          <path d="M214 100L184 262M226 100L256 262M210 100H230" strokeWidth="5" />
          <path d="M208 134H232M202 166H238M196 198H244M190 230H250" strokeWidth="4" />
          <path d="M104 262V238H164V262Z" fill="#9aa2ab" />
          <path d="M122 238V228H146V238M104 249H164" />
          {/* Ваза, которой не повезло */}
          <path d="M38 262L44 246L54 254L62 244L70 262Z" fill="#fff" />
          <path d="M80 262L86 254L92 262Z" fill="#fff" />
        </>
      }
    >
      <Spot
        slug="naveshka-polok-i-karnizov"
        citySlug={citySlug}
        label="Полка упала"
        service="Навеска полок и карнизов"
        box={[30, 52, 160, 172]}
        at={[74, 40]}
      >
        <path d="M46 72L170 142" strokeWidth="17" />
        <path d="M46 72L170 142" stroke={RED} strokeWidth="11" />
        <circle cx="50" cy="60" r="4" fill={INK} />
        <path d="M168 84V100M160 92H176" stroke="#9aa2ab" />
        <path d="M92 84L108 54L122 61L106 92Z" fill="#dfe3e7" />
        <path d="M118 97L132 66L145 73L131 105Z" fill="#fff" />
        <path className="fall" d="M150 160L186 170L181 186L145 176Z" fill={RED} />
        <path className="fall" d="M112 178L142 200L132 213L102 191Z" fill="#fff" />
      </Spot>
      <Spot
        slug="sborka-mebeli"
        citySlug={citySlug}
        label="Шкаф не собран"
        service="Сборка мебели"
        box={[268, 76, 134, 190]}
        at={[408, 46]}
        end
      >
        <rect x="286" y="82" width="106" height="180" fill="#eceff2" />
        <path d="M286 142H392M286 202H392" stroke="#9aa2ab" />
        <path d="M339 82H392V262H339Z" fill={RED} />
        <path d="M350 166V184" stroke="#fff" strokeWidth="5" />
        <path d="M272 262L300 108L324 112L298 262Z" fill="#fff" />
        <path d="M304 178V190" />
      </Spot>
    </Room>
  );
}

export function WindowRoom({ citySlug }: RoomProps) {
  return (
    <Room
      wall="#eceff2"
      scene={
        <>
          <path d="M0 262H420" />
          <rect x="66" y="208" width="150" height="42" rx="6" fill="#fff" />
          <path d="M84 208V250M102 208V250M120 208V250M138 208V250M156 208V250M174 208V250M192 208V250" />
          <path d="M330 -4V36" />
          <path d="M298 66Q298 36 330 36Q362 36 362 66Z" fill="#fff" />
          <circle cx="330" cy="72" r="7" fill="#c3cad1" />
          {/* Кот всё видел */}
          <path d="M252 262Q244 222 274 214Q304 222 296 262Z" fill={INK} />
          <path d="M256 208L254 184L266 192H282L294 184L292 208Q286 220 274 220Q262 220 256 208Z" fill={INK} />
          <path d="M268 203V205M283 203V205" stroke="#fff" strokeWidth="5" />
          <path d="M254 258Q230 262 232 240" strokeWidth="8" />
        </>
      }
    >
      <Spot
        slug="moyka-okon"
        citySlug={citySlug}
        label="Не мыли с Навруза"
        service="Мойка окон"
        box={[36, 30, 212, 168]}
        at={[70, 172]}
      >
        <rect x="48" y="36" width="188" height="142" fill={RED} />
        <rect x="59" y="47" width="78" height="120" fill="#f7f9fa" />
        <rect x="147" y="47" width="78" height="120" fill="#f7f9fa" />
        <path d="M59 146L84 112L100 130L118 98L137 132V167H59ZM147 128L166 104L188 134L204 116L225 142V167H147Z" fill="#c3cad1" strokeWidth="2" />
        <path d="M70 66Q90 56 82 76T108 72M160 72Q184 58 178 82T212 74M164 96Q174 90 172 100" stroke="#8f979f" strokeWidth="5" opacity=".7" />
        <path d="M40 184H244" strokeWidth="11" />
        <path d="M40 184H244" stroke="#fff" strokeWidth="5" />
      </Spot>
      <Spot
        slug="elektriki"
        citySlug={citySlug}
        label="Искрит"
        service="Электрики"
        box={[334, 148, 64, 88]}
        at={[408, 112]}
        end
      >
        <rect x="342" y="184" width="48" height="48" rx="10" fill={RED} />
        <circle cx="357" cy="208" r="4.500" fill="#fff" stroke="none" />
        <circle cx="375" cy="208" r="4.500" fill="#fff" stroke="none" />
        <path className="spark" d="M352 176L346 164M366 174V154M380 176L387 163" strokeWidth="4" />
      </Spot>
    </Room>
  );
}

/** Какая комната иллюстрирует услугу или всё направление каталога. */
export const ROOM_BY_CATEGORY: Record<string, (props: RoomProps) => React.JSX.Element> = {
  "santehnika-i-elektrika": Bathroom,
  "remont-bytovoy-tehniki": Kitchen,
  elektriki: WindowRoom,
  konditsionery: LivingRoom,
  "televizory-i-melkaya-tehnika": LivingRoom,
  klining: WindowRoom,
  "usto-na-chas": RepairRoom,
  "repetitory-i-avtoinstruktory": KidsRoom,
};
