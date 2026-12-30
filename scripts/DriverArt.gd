extends RefCounted


const LOOKS := {
	"kugong":"dfdaf3 long valkyrie", "algebra":"beb0ef long crown",
	"chaos":"392449 twin phones", "change":"ffcc65 bob goggles",
	"reverse":"ed8a49 bob cat", "late":"bfa3ed long moon",
	"tofu":"27233c topknot pin", "frog":"ffcf62 sweep laurel",
	"debt":"4a3941 short beard", "guitar":"694236 short bear",
	"refill":"9f583f braid patch", "read":"29324d short glasses",
	"bento":"573138 short goggles", "chores":"443046 buns flower",
	"duvet":"ffdfa1 long bunny", "wind":"8ddfc0 long elf",
	"assistant":"97d9ed long comms", "tea":"282535 buns flower",
	"clause":"c58860 bob glasses", "peanut":"a65c39 bob bear",
	"key":"9c533d braid witch", "eye":"333d6b short visor",
	"beat":"e8a24d short cat", "first":"30243b topknot flower",
	"meat":"553739 short band", "material":"885446 bob glasses",
	"parent":"443444 short helmet",
	"lim_aegis":"31253f long pin", "lim_valkyrie":"cb3631 long cat",
	"lim_marshal":"726263 sweep commander", "lim_whale":"adcdf8 short visor",
	"lim_pity":"cdd9ff long witch", "lim_checkin":"e6e5ef long pin",
	"lim_dex":"cdd6ea short cat", "lim_endless":"b13e60 long cap",
	"std_star":"a5afcb sweep badge", "std_magic":"f2cd82 long crown",
	"std_xian":"d3e1f2 long pin", "std_wild":"eeeae3 short cat",
	"std_iron":"923148 long cap", "leg_skyeye":"20243a sweep visor",
	"leg_reddrake":"cf3342 long dragon", "leg_cinnabar":"302337 pony pin",
	"leg_elixir":"273d3f long laurel", "leg_shark":"33243b bob badge",
	"leg_panther":"2b2138 short cat", "leg_ironhammer":"532e28 short goggles",
	"leg_bulwark":"c39350 pony badge", "ep_silverblade":"a1acc6 sweep comms",
	"ep_starmap":"33346b bob glasses", "ep_alchemy":"bc753e long goggles",
	"ep_larkflute":"293352 long flower", "ep_blastrock":"fac553 short phones",
	"ep_rivethunter":"323147 short badge", "ep_thunderfox":"ebe3ef short cat",
	"ep_crimsonforge":"342537 topknot band", "ep_nightcrow":"352a48 long laurel",
	"ep_hymn":"f4d38d long laurel", "rare_quantum":"6b3b30 short visor",
	"rare_icicle":"83b6ee bob crown", "rare_obsidian":"292844 sweep badge",
	"rare_tigercub":"f49a3a bob cat", "rare_diviner":"3d2b45 topknot pin",
	"rare_greatsword":"302336 short band", "rare_runeboard":"e3dcef long moon",
	"rare_windblade":"29253c sweep band", "rare_holyshield":"e4e2f6 long crown",
	"rare_herbalist":"272742 braid flower", "rare_hyena":"c59050 short bear",
	"rare_moongame":"252840 long moon", "rare_nano":"8cdece pony visor",
	"rare_sledge":"383035 short band", "rare_apothecary":"c3bbcf short monocle",
	"rare_tracker":"cba367 short goggles", "rare_reddeer":"b3643c long deer",
	"rare_flamepupil":"ed5463 short badge", "rare_snowferret":"f297bb long bear",
	"rare_drill":"272537 short glasses", "rare_nightpatrol":"46465a short beard",
	"rare_inspector":"a55236 topknot goggles", "com_drillmaster":"915339 short cap",
	"com_redsparrow":"ed6732 short laurel", "com_blasttrainee":"763f43 bob witch",
	"com_courier":"2c2a45 short phones", "com_runescribe":"e8bf7e topknot flower",
	"com_scribe":"2a2943 long band", "com_watermirror":"91c8fb short badge",
	"com_nightmechanic":"6f4734 short goggles", "com_blackcat":"282445 long cat",
	"com_shellcollector":"2c2639 short none", "com_minelamp":"814333 twin helmet",
	"com_firecharger":"302434 short helmet", "com_nightwatch":"68453e short moon",
	"com_spiritcook":"513139 bob band", "com_startailor":"e8b45d sweep none",
	"com_talisman":"31253d long pin", "com_hangarcheck":"4b3530 short glasses",
	"com_cheetah":"bd7e44 bob bear", "com_hillwatch":"302339 sweep none",
	"com_herbgather":"cf8b91 braid flower", "com_sheepseam":"f3d8a3 long ram",
	"com_wolfpup":"704645 short cat", "com_shieldtest":"2d2d43 short comms",
	"com_bannerboy":"49394b short none", "com_coldchain":"bdaedf bob phones"
}

const DEFS := """
<defs>
 <linearGradient id="hair" x2="12%" y2="100%">
  <stop stop-color="@shine"/><stop offset=".47" stop-color="@hair"/><stop offset=".9" stop-color="@low"/><stop offset="1" stop-color="@tip"/>
 </linearGradient>
 <linearGradient id="coat" x2="20%" y2="100%">
  <stop stop-color="@light"/><stop offset=".6" stop-color="@coat"/><stop offset="1" stop-color="@shade"/>
 </linearGradient>
 <linearGradient id="steel" x2="28%" y2="100%">
  <stop stop-color="#ebf2fb"/><stop offset=".32" stop-color="#92a2bd"/><stop offset=".35" stop-color="#46506a"/><stop offset=".84" stop-color="#232b43"/><stop offset="1" stop-color="#627697"/>
 </linearGradient>
 <linearGradient id="gold" x2="24%" y2="100%">
  <stop stop-color="#fff9c7"/><stop offset=".45" stop-color="#f9c76a"/><stop offset=".8" stop-color="#995737"/><stop offset="1" stop-color="#ffe495"/>
 </linearGradient>
 <linearGradient id="skin" x2="0%" y2="100%">
  <stop stop-color="@blush"/><stop offset=".44" stop-color="@peach"/><stop offset=".83" stop-color="@face"/><stop offset="1" stop-color="@peach"/>
 </linearGradient>
 <linearGradient id="eye" x2="0%" y2="100%">
  <stop stop-color="#201937"/><stop offset=".55" stop-color="@iris"/><stop offset="1" stop-color="@glint"/>
 </linearGradient>
 <linearGradient id="padding" x2="28%" y2="100%">
  <stop stop-color="#665875"/><stop offset=".39" stop-color="#393450"/><stop offset=".93" stop-color="#15142b"/>
 </linearGradient>
 <linearGradient id="glove" x2="26%" y2="100%">
  <stop stop-color="#807080"/><stop offset=".33" stop-color="#4d4259"/><stop offset=".73" stop-color="#2f2336"/><stop offset="1" stop-color="#16162b"/>
 </linearGradient>
 <linearGradient id="brass" x2="28%" y2="100%">
  <stop stop-color="#ffe7a8"/><stop offset=".37" stop-color="#af704b"/><stop offset=".46" stop-color="#633c30"/><stop offset=".87" stop-color="#382930"/><stop offset="1" stop-color="#bb7952"/>
 </linearGradient>
 <radialGradient id="rose">
  <stop stop-color="#ff637c" stop-opacity=".53"/><stop offset="1" stop-color="#fe6589" stop-opacity="0"/>
 </radialGradient>
</defs>
"""
const SUITS := preload("res://scripts/DriverCostume.gd")


const HEAD_BASE := """
<path fill="@deep" stroke-width="2.2" d="M38 54Q30 11 78 12Q126 10 123 56L110 78L93 83L57 82Z"/>
<path fill="@peach" stroke-width="1.8" d="M48 59C38 48 31 58 37 68Q39 75 49 73ZM112 59C122 48 129 58 123 68Q121 75 111 73Z"/>
<path stroke="@blush" stroke-width="2" fill="none" d="M39 62L44 65L42 68M121 62L116 65L118 68"/>
"""
const JAW := {
	"officer":"M42 54Q45 21 80 23Q115 21 118 54L115 67Q112 81 86 90Q80 92 74 90Q48 81 45 67Z",
	"veteran":"M40 54L44 33L65 22L94 21L114 32L119 56L115 70L105 84L91 89L68 89L54 84L43 71Z",
	"cadet":"M42 54Q44 22 80 22Q116 22 118 54L116 68Q112 82 91 87L80 90L69 87Q48 82 44 68Z",
	"scout":"M41 54Q43 23 80 22Q117 23 119 54L117 70Q113 84 91 88Q80 90 69 88Q47 84 43 70Z",
	"captain":"M42 54Q46 21 80 22Q114 21 118 54L115 68L107 79L88 89L80 90L72 89L53 79L45 68Z"
}
const CHEEKS := """
<ellipse cx="54" cy="73" rx="7" ry="3.3" fill="url(#rose)" stroke="none"/>
<ellipse cx="106" cy="73" rx="7" ry="3.3" fill="url(#rose)" stroke="none"/>
<path stroke="#dc6675" opacity=".72" stroke-width=".8" d="M51 72L50 74M54 72L53 74M57 72L56 74M104 72L103 74M107 72L106 74M110 72L109 74"/>
<path fill="@blush" stroke="none" d="M79 70L80 68L81 71Z"/>
"""
const STUBBLE := """
<path fill="#663332" opacity=".36" stroke="none" d="M44 58L53 75L67 83L75 81L83 83L93 81L106 74L116 56L114 70L104 83L91 88L68 88L54 83L45 70Z"/>
<path stroke="#674238" fill="none" opacity=".85" stroke-width="1.1" d="M52 72L55 75M109 69L106 74M55 78L56 81M59 80L60 84M63 81L65 85M68 83L69 86M72 84L72 87M77 85L77 87M82 86L83 84M87 87L89 83M93 86L95 82M99 83L101 80M105 81L107 77"/>
<path fill="#a34e34" stroke="none" d="M80 54L75 66L83 70L78 65ZM48 61L55 67L65 67L57 69ZM111 61L105 67L94 67L104 69ZM95 67Q104 68 105 78L102 72Z"/>
<path stroke="#fff1be" d="M81 62L79 65"/>
<path fill="#733c33" stroke="none" d="M75 80Q82 84 88 80Z"/>
"""
const EYE_LID := {
	"officer":"M-12 -6Q-1 -10 11 0Q8 9 -3 7Q-11 6 -12 -6Z",
	"scout":"M-11 -5Q-1 -11 11 -4Q13 9 0 9Q-11 9 -11 -5Z",
	"cadet":"M-11 -5Q-3 -9 10 -2Q12 7 0 7Q-11 6 -11 -5Z",
	"captain":"M-12 -5Q-6 -7 11 -2Q10 6 1 6Q-9 6 -12 -5Z",
	"veteran":"M-12 -4Q-1 -5 11 -1Q6 5 -4 4Q-9 3 -12 -4Z"
}
const LASHES := {
	"officer":"M-15 -10L-11 -9L-12 -12L-8 -9Q3 -9 12 1Q6 -3 -3 -5L-10 -5L-8 3L-14 -4L-11 -3Z",
	"scout":"M-14 -9L-10 -7L-11 -11L-7 -8Q6 -12 12 -2Q1 -10 -9 -4L-9 3L-14 -5L-11 -4Z",
	"cadet":"M-13 -7Q0 -11 12 -1Q4 -5 -10 -5L-9 2Z",
	"captain":"M-14 -7Q-7 -9 12 -1Q4 -3 -10 -4L-8 2Z",
	"veteran":"M-14 -5Q-6 -8 12 -1L10 1Q5 -2 -10 -3L-7 2Z"
}
const IRIS := """
<ellipse cx="1" cy="0" rx="6.3" ry="6.4" fill="url(#eye)" stroke="#261b38" stroke-width="1.1"/>
<ellipse cx="1" cy="-1" rx="2.65" ry="3.8" stroke="none" fill="@pupil"/>
<path fill="@glint" stroke="none" d="M-4 2Q1 7 6 2Q2 9 -4 2Z"/>
<path fill="white" stroke="none" d="M-3 -5L-2 -3L0 -2L-2 -1L-3 1L-4 -1L-6 -2L-4 -3Z"/>
<circle cx="4.4" cy="1.8" r="1.05" stroke="none" fill="#ffffff"/>
<circle cx="-.6" cy="4.4" r=".65" stroke="none" fill="#ffffff"/>
"""
const GAZE := """
<path fill="#fff3dc" stroke="none" d="M-6 1L-2 3L-4 2Z"/>
<path fill="url(#eye)" stroke="#22182c" stroke-width="1.15" d="M-5 -4L6 -3Q6 4 1 4Q-5 4 -5 -4Z"/>
<path fill="#261927" stroke="none" d="M-1 -3H3V1L1 3L-1 1Z"/>
<circle cx="-2.7" cy="-.7" r="1.2" stroke="none" fill="#fff3df"/>
<path fill="@glint" stroke="none" d="M2 3L4 1L5 2Z"/>
"""
const SEAT := """
<path fill="url(#steel)" stroke-width="2.6" d="M29 67L47 58H113L131 67L141 105L131 140L113 151H47L29 140L19 105Z"/>
<path fill="#161d30" stroke-width="2" d="M34 69L46 63H114L126 69L136 103L125 138L109 146H51L35 138L24 103Z"/>
<path fill="url(#padding)" stroke-width="1.8" d="M46 67H114L122 91L110 123L115 139H45L50 123L38 91Z"/>
<path stroke="#4c5274" stroke-width="1.3" fill="none" d="M54 116L106 116M50 129L110 129"/>
<path fill="url(#steel)" stroke-width="1.6" d="M31 121L53 128L63 144H97L107 128L129 121L118 148L108 154H52L42 148Z"/>
<path fill="#0d1729" d="M69 144H91L88 152H72Z"/>
<path fill="@accent" stroke="none" d="M74 146H86L85 149H75Z"/>
"""
const STRUT := """
<path fill="#161a32" stroke-width="2.4" d="M15 117L23 116L37 125L44 145L28 140Z"/>
<path fill="url(#steel)" d="M18 118L33 123L38 141L28 137Z"/>
<path fill="@accent" d="M25 128L32 131L34 138L29 135Z"/>
<path fill="url(#steel)" stroke-width="1.9" d="M41 122L54 122L60 147L52 153L36 148Z"/>
<path fill="#1b2034" d="M43 125L51 125L54 139L40 144Z"/>
<path fill="@glint" stroke="none" d="M39 145L47 141L49 147L43 147Z"/>
"""

const PANEL := {
	"star":"""
<path fill="url(#steel)" stroke-width="1.9" d="M11 114L32 114L46 129L39 135L20 134L10 120Z"/>
<path fill="#132441" stroke-width="1.5" d="M15 117L31 117L39 129H23Z"/>
<path fill="@accent" stroke="none" d="M16 115H30L33 117H18Z"/>
<path stroke="@glint" stroke-width=".8" d="M23 125L27 119L35 126H26Z" fill="none"/>
""",
	"iron":"""
<path fill="url(#brass)" stroke-width="2.2" d="M12 111H35L46 123L43 132H18L9 120Z"/>
<path fill="#35232d" stroke-width="1.4" d="M15 115H33L40 126H20Z"/>
<path stroke="#f0ad57" stroke-width="1.2" d="M18 129H40M15 121L14 119"/>
<path fill="#d8a056" stroke="none" d="M22 124L19 117H22L26 124ZM27 124L24 117H27L31 124ZM32 124L29 117H32L36 124Z"/>
""",
	"xian":"""
<path fill="url(#gold)" stroke-width="1.8" d="M8 108Q29 117 44 116L42 130Q28 137 20 132L12 132L16 126Z"/>
<path fill="#112c3a" d="M14 114Q23 120 40 118L36 129L23 130Z"/>
<path stroke="#f4cf81" d="M26 121L33 128L37 123Z" fill="@accent"/>
<path fill="@trim" stroke="url(#gold)" stroke-width="1.2" d="M18 130L22 141L18 149L14 142Z"/>
""",
	"arcane":"""
<path fill="url(#gold)" stroke-width="2.1" d="M13 113L26 106L43 118L42 132L29 138L12 130Z"/>
<path fill="#211932" d="M15 115L26 110L40 119L38 129L29 134L15 128Z"/>
<path fill="@accent" stroke="url(#gold)" stroke-width="1" d="M20 120L26 112L36 122L30 131Z"/>
<path fill="@glint" stroke="none" d="M26 114L28 123L21 120Z"/>
""",
	"wild":"""
<path fill="url(#coat)" stroke-width="2" d="M10 122L14 111L32 109L45 121L39 132L22 135Z"/>
<circle cx="26" cy="122" r="10" fill="#181629" stroke="url(#steel)" stroke-width="2"/>
<circle cx="26" cy="122" r="5.3" fill="@shade" stroke="@accent" stroke-width="1.6"/>
<path fill="none" stroke="@glint" stroke-width="1.2" d="M22 128L25 129L30 128"/>
"""
}
const SUIT := """
<path fill="#1b2439" stroke-width="2.3" d="M57 82H103L111 97L104 127H56L49 97Z"/>
<path fill="url(#coat)" stroke-width="1.6" d="M49 82L68 86L80 100L92 86L111 82L104 96L103 121L92 118L88 106L80 110L72 106L68 118L57 121L56 96Z"/>
<path fill="none" stroke="url(#gold)" stroke-width="2" d="M58 84L72 105L80 109L88 105L102 84M80 108V120"/>
<path fill="@trim" d="M56 113L80 117L104 113L103 122L80 126L57 122Z"/>
<path fill="url(#steel)" d="M73 116H87V125H73Z"/>
<path fill="@accent" d="M76 118H84V123H76Z"/>
"""
const PIN := {
	"star":"""<path fill="url(#steel)" stroke-width="1.5" d="M58 93L80 98L102 93L94 101L80 108L66 101Z"/><path fill="@accent" stroke="url(#gold)" d="M74 99L80 93L86 99L80 106Z"/>""",
	"iron":"""<path fill="#29253d" stroke-width="1.6" d="M45 88L57 85L68 95L58 104L46 104ZM115 88L103 85L92 95L102 104L114 104Z"/><path stroke="url(#gold)" stroke-width="2.5" fill="none" d="M48 94L56 92L61 96M112 94L104 92L99 96M48 99L56 97L59 99M112 99L104 97L101 99"/>""",
	"arcane":"""<path fill="@shade" stroke="url(#gold)" stroke-width="1.5" d="M41 89Q47 106 73 104L80 113L87 104Q113 106 119 89L91 94L80 90L69 94Z"/><path fill="@glint" stroke="url(#gold)" stroke-width="1.8" d="M80 91L88 99L80 109L72 99Z"/>""",
	"xian":"""<path fill="@trim" stroke="url(#gold)" stroke-width="1.3" d="M56 87L81 103L99 89L107 91L67 117L65 112L74 107L53 93Z"/><circle cx="84" cy="104" r="4" fill="@accent" stroke="url(#gold)"/>""",
	"wild":"""<path fill="url(#coat)" stroke-width="1.7" d="M56 83L80 92L104 83L102 97L88 103L67 101L54 109L56 99Z"/><path fill="none" stroke="@glint" stroke-width="1.8" d="M60 94L85 99L100 92M67 99L59 105"/>"""
}
const LEG := """
<path fill="url(#padding)" stroke-width="2.2" d="M77 140L78 126Q76 114 68 114Q56 113 56 130L56 141Z"/>
<path fill="@coat" stroke="none" d="M58 125Q59 114 69 116Q63 116 61 127Z"/>
<path fill="@shade" stroke="url(#gold)" stroke-width="1.5" d="M57 132Q65 122 76 131V140H56Z"/>
<path fill="url(#steel)" stroke-width="2" d="M57 136Q68 127 76 136L75 149L71 154H60L56 149Z"/>
<path fill="#262638" stroke-width="1.1" d="M58 139Q65 133 74 139V147L71 152H60L58 147Z"/>
<path fill="@accent" stroke="none" d="M60 141L66 136L72 141H70L66 139L62 142Z"/>
<path stroke="#696485" stroke-width="1" d="M61 145H71M61 148H71"/>
"""

const UPPER := """
<path fill="url(#coat)" stroke-width="2.1" d="M-7 0Q-6 -7 0 -7Q6 -7 8 0L8 19Q7 27 0 27Q-7 27 -8 19Z"/>
<path fill="@shade" stroke="none" d="M-7 4L-2 -2L-5 7L-1 14L-5 13L-2 20L6 21Q-2 31 -7 19Z"/>
<path fill="@light" stroke="none" d="M3 -4Q7 0 5 9L3 5L1 5Z"/>
<path fill="none" stroke="url(#gold)" stroke-width="1.5" d="M-6 8L0 11L7 8"/>
"""
const CUFF := """
<path fill="url(#glove)" stroke-width="2.1" d="M-8 1Q-8 -5 -2 -6H3Q8 -5 8 0L6 19L0 23L-7 20Z"/>
<path fill="@coat" stroke-width="1.2" d="M-8 -1L-1 1L8 -1L8 9L0 12L-8 8Z"/>
<path fill="@light" stroke="none" d="M3 2L7 1L6 7L3 8Z"/>
<path fill="none" stroke="url(#gold)" stroke-width="1.9" d="M-7 8L0 11L7 8"/>
<path stroke="@glint" stroke-width="1.25" d="M-4 2L-1 3"/>
"""
const LEVER := """
<path fill="url(#steel)" stroke-width="2.1" d="M-4 0L-5 -24H5L4 0Z"/>
<path fill="url(#glove)" stroke-width="1.6" d="M-5 -23L-6 -9L6 -9L5 -23Z"/>
<path fill="none" stroke="#9692be" stroke-width=".9" d="M-4 -19H4M-4 -15H4M-4 -11H4"/>
<ellipse cy="-24" rx="6" ry="4.4" stroke-width="1.85" fill="@accent"/>
<ellipse cx="-1" cy="-25" rx="2.7" ry="1.5" fill="white" stroke="none"/>
<path fill="url(#steel)" stroke-width="2" d="M-7 -2L-4 -6H4L7 -2V3H-7Z"/>
<path fill="@accent" stroke="none" d="M-4 -3H4V0H-4Z"/>
<path stroke="white" d="M-3 -2H1"/>
"""
const HAND := """
<path fill="url(#glove)" stroke-width="2" d="M-9 -4L-6 -8L1 -9Q7 -8 7 -5L8 4L4 9L-5 8L-9 4Z"/>
<path fill="url(#glove)" stroke-width="1.6" d="M4 -2Q5 -7 9 -5Q12 -2 8 3L4 4Z"/>
<path fill="none" stroke="#22172c" stroke-width="1.35" d="M-8 -3L2 -4M-8 1L2 0M-8 5L1 4"/>
<path fill="#fce8ec" opacity=".76" stroke="none" d="M-8 -5L-5 -8L0 -8L-4 -6ZM-8 -1L-6 -2L-3 -2L-6 0ZM-8 3L-6 2L-4 2L-6 4Z"/>
<path fill="@coat" stroke-width="1.25" d="M-7 6L5 7L5 11L-6 11Z"/>
<path stroke="@glint" d="M-5 8L2 9"/>
"""

const FRINGE := """
<path fill="url(#hair)" stroke-width="2.4" d="M36 57Q32 29 52 18Q63 10 78 12Q92 6 108 18Q128 31 124 58L120 53Q122 78 106 82Q114 73 110 52L111 57Q99 52 94 39Q91 46 95 50Q87 48 82 38Q78 49 85 56Q71 50 69 39Q61 51 47 54L51 50Q45 64 52 79Q36 70 39 52Z"/>
<path fill="@shine" opacity=".82" stroke="none" d="M38 41Q44 15 70 15Q49 20 38 41ZM77 14Q96 9 110 24Q95 12 77 14Z"/>
<path fill="@low" opacity=".9" stroke="none" d="M43 49Q62 42 71 26L68 39L58 47L61 43L47 52ZM70 38Q73 44 80 49Q77 40 81 30Q75 38 76 41ZM95 31Q101 46 109 48L109 53Q97 47 95 31ZM110 40Q120 55 114 70Q121 62 117 50Z"/>
<path fill="none" stroke="@low" stroke-width="1" d="M49 42Q55 25 72 19M78 16Q64 24 64 33M82 17Q93 19 102 34M82 23Q84 34 91 41M112 31Q121 40 119 50"/>
<path fill="#fffcf5" stroke="none" opacity=".62" d="M44 35L49 29L51 29L48 35L52 30L62 27L58 33L54 33L51 36ZM66 28L70 26L68 30L64 32ZM91 25L98 27L102 31L94 29ZM103 30L108 30L113 36L108 35Z"/>
"""
const SHORT := """
<path fill="url(#hair)" stroke-width="2.3" d="M39 66L34 57L37 42L31 46L42 30L34 33Q41 18 60 18L55 13Q69 11 77 15Q86 7 106 12L103 16Q119 19 126 37L121 35L127 51L121 50L118 69L111 56L108 41L102 46L104 39L85 50L89 39L69 51L71 42L57 49L56 42L48 52L47 65L43 60Z"/>
<path fill="@low" stroke="none" d="M36 55L53 40L41 59ZM54 39L70 27L59 44ZM65 40L93 26L74 43L75 38ZM83 39L107 26L91 42L92 36ZM110 30L121 50L117 59Z"/>
<path fill="none" stroke="@low" stroke-width="1.2" d="M43 34L65 22M60 34L77 18M79 30L101 17M100 32L107 23"/>
<path fill="#fffef5" opacity=".54" stroke="none" d="M42 34L52 24L61 24L55 27L56 29ZM65 24L71 21L68 25L75 22L70 28L61 28ZM94 17L102 19L91 22L83 21Z"/>
"""
const LONG := """
<path fill="url(#hair)" stroke-width="2.4" d="M39 44Q20 94 11 91Q18 97 30 91L21 111Q36 111 42 103Q39 115 57 125L62 51Z"/>
<path fill="@tip" stroke="none" d="M41 61Q32 81 21 90Q37 85 40 74L29 107Q41 98 44 86Z"/>
"""
const TWIN := """
<path fill="url(#hair)" stroke-width="2.5" d="M55 30Q42 0 26 13C10 28 31 58 8 80Q16 87 23 78Q17 89 24 98Q33 86 37 56L44 62Q33 30 55 30Z"/>
<path fill="@tip" stroke="none" d="M26 28Q33 59 18 77Q34 66 26 28ZM31 20Q39 17 48 28L35 25Z"/>
<path fill="url(#gold)" d="M35 22L47 16L55 25L39 34Z"/>
"""
const BRAID := """
<path fill="@tip" stroke-width="2" d="M40 86L43 110L34 101L26 105L29 90Z"/>
<path fill="url(#hair)" stroke-width="2" d="M39 57Q25 67 33 76Q23 83 32 91Q45 95 42 81Q50 74 44 67Z"/>
<path fill="none" stroke-width="1.5" d="M33 76L42 82M43 68L33 76"/>
<path fill="@accent" d="M29 90L42 89V95L29 96Z"/>
"""
const BUN := """
<circle cx="44" cy="28" r="16.5" fill="url(#hair)" stroke-width="2.5"/>
<path fill="none" stroke="@shine" stroke-width="2" d="M33 30Q32 15 45 15M37 32Q41 18 53 22"/>
<path fill="url(#coat)" d="M31 33L53 24L53 32L28 46Z"/>
"""

const BADGE := """
<path fill="url(#gold)" stroke-width="1.4" d="M36 37L49 30L55 35L43 44Z"/>
<path fill="@glint" d="M41 37L48 33L51 35L44 40Z"/>
"""
const LEAF := """
<path fill="url(#gold)" stroke-width="1.4" d="M42 48Q32 41 26 25L39 32L38 16L46 27L50 22L49 37Z"/>
<path fill="@accent" d="M42 42L34 31L41 37L42 29L45 35Z"/>
<path fill="@glint" d="M42 43L46 39L49 43L46 49Z"/>
"""
const HEADSET := """
<ellipse cx="38" cy="60" rx="11" ry="16" fill="url(#steel)" stroke-width="2.4"/>
<ellipse cx="35" cy="60" rx="8" ry="13" fill="#1a203b" stroke="@glint" stroke-width="1.8"/>
<path fill="none" stroke="@accent" stroke-width="1.35" d="M29 60H31L33 55L35 66L37 53L39 63L41 60"/>
"""
const GEM := """
<path fill="url(#gold)" stroke-width="1.1" d="M40 76L45 85L40 94L35 85Z"/>
<path fill="@glint" stroke="none" d="M40 79L42 85L40 90L37 85Z"/>
"""
const EAR := """
<path fill="url(#hair)" stroke-width="2.4" d="M34 46Q25 36 30 7Q49 10 58 26L45 24L49 29L41 32L44 36Z"/>
<path fill="#ff9d94" stroke-width="1.3" d="M35 36L34 14L48 24L41 26L43 29Z"/>
<path fill="#fff2cd" stroke="none" d="M33 30L39 35L39 31L42 33L38 40L35 37Z"/>
"""
const VISOR := """
<path fill="@accent" fill-opacity=".21" stroke="@glint" stroke-width="1.4" d="M47 48L79 44L76 61L52 62Z"/>
<path fill="#e0fcff" opacity=".62" stroke="none" d="M51 51L60 48L53 58ZM55 59L62 48L65 48L59 59Z"/>
<path stroke="white" stroke-width="1.4" d="M48 48L59 47M68 60H74L75 55"/>
"""
const CAP := """
<path fill="url(#steel)" stroke-width="2.2" d="M39 38L30 24Q47 6 72 7L113 13L129 29L111 40Z"/>
<path fill="#1a2239" stroke-width="1.7" d="M38 38Q78 24 121 38L116 41Q79 37 44 43Z"/>
<path stroke="url(#gold)" stroke-width="2.4" fill="none" d="M41 33Q80 20 119 34"/>
<path fill="url(#gold)" d="M68 16L77 19L82 13L86 19L96 15L82 31Z"/>
<path fill="@glint" d="M78 22L82 17L86 22L82 26Z"/>
"""
const BAND := """
<path fill="url(#coat)" stroke-width="1.8" d="M36 41Q77 24 124 41L121 30Q84 12 40 29Z"/>
<path fill="none" stroke="@glint" stroke-width="1.4" d="M41 37Q80 21 119 37"/>
"""
const BOW := """
<path fill="url(#coat)" stroke-width="2" d="M44 34Q25 12 22 30L29 37Q20 50 30 52L45 43L54 48L55 29Z"/>
<circle cx="42" cy="38" r="6" fill="url(#gold)"/>
<circle cx="42" cy="38" r="2.7" fill="@glint"/>
"""
const ROUND := """
<circle cx="39" cy="26" r="15.5" fill="url(#hair)" stroke-width="2.4"/>
<circle cx="39" cy="26" r="9.5" fill="#ef9b8e" stroke-width="1.7"/>
"""
const WITCH := """
<path fill="url(#coat)" stroke-width="2.6" d="M25 46L43 34Q48 22 53 12L106 4L119 21L96 16L106 28L137 33Q90 26 25 46Z"/>
<path stroke="url(#gold)" stroke-width="3.2" fill="none" d="M47 28Q65 21 98 21"/>
<path fill="url(#gold)" d="M56 17L61 22L68 20L65 26L70 31L61 30L56 35L55 28L48 25L55 23Z"/>
"""
const CROWN := """
<path fill="url(#gold)" stroke-width="2" d="M51 17L69 25L64 11L76 17L80 5L86 17L97 11L93 25L111 17L101 32L80 37L59 32Z"/>
<path fill="@accent" d="M74 26L80 15L87 26L80 34Z"/>
<path fill="white" stroke="none" d="M76 25L80 19L79 25Z"/>
"""
const GLASSES := """
<circle cx="62" cy="61" r="12.5" fill="@accent" fill-opacity=".1" stroke-width="1.6"/>
<circle cx="98" cy="61" r="12.5" fill="@accent" fill-opacity=".1" stroke-width="1.6"/>
<path fill="none" d="M74 60Q80 56 86 60M49 59L43 56M111 59L116 56" stroke-width="1.75"/>
<path fill="none" stroke="white" stroke-width="1.1" d="M52 60Q53 52 61 51M88 60Q89 52 97 51"/>
"""
const HORN := """
<path fill="url(#gold)" stroke-width="2" d="M45 34Q24 22 32 6Q36 20 55 22Z"/>
<path fill="#231c38" d="M44 30Q31 22 32 10Q35 20 46 24Z"/>
"""
const DEER := """
<path fill="none" stroke="#42253a" stroke-width="5" d="M48 31L35 23L30 7M34 21L24 16L21 11M40 26L45 11"/>
<path fill="none" stroke="#ffbc67" stroke-width="2" d="M48 31L35 23L30 7M34 21L24 16L21 11M40 26L45 11"/>
"""
const BUNNY := """
<path fill="url(#hair)" stroke-width="2.4" d="M51 26Q38 4 27 22Q2 79 24 91Q38 92 33 56Q34 25 48 35Z"/>
<path fill="#f09791" stroke="none" d="M30 29Q10 70 24 84Q30 84 27 57Z"/>
"""
const HELMET := """
<path fill="url(#coat)" stroke-width="2" d="M36 37Q39 10 80 9Q121 10 124 37L130 42Q81 37 30 42Z"/>
<path fill="url(#steel)" stroke-width="1.5" d="M68 9H92L90 37H70Z"/>
<circle cx="80" cy="28" r="10.5" fill="#222741" stroke-width="2"/>
<circle cx="80" cy="28" r="7" fill="#fff6bc"/>
<circle cx="77" cy="25" r="3" fill="white" stroke="none"/>
"""

static func pair(shape: String) -> String:
	return shape + '<g transform="translate(160 0) scale(-1 1)">' + shape + '</g>'

static func accessory(kind:String) -> String:
	match kind:
		"none": return ""
		"monocle": return SUITS.FOCUS_RING
		"moon": return pair(GEM) + '<path fill="url(#gold)" stroke-width="1.6" d="M55 20A14 14 0 1 0 65 39Q44 43 55 20Z"/>'
		"crown": return CROWN + pair(GEM)
		"laurel": return pair(LEAF)
		"visor": return VISOR + BADGE
		"band": return BAND
		"beard": return '<path fill="@low" d="M69 76Q73 71 80 74Q87 71 91 76L84 78L80 76L76 78Z"/>'
		"witch": return WITCH
		"pin": return BOW + GEM + '<path fill="url(#gold)" d="M27 39L56 21L59 24L27 42Z"/>'
		"flower": return BOW
		"comms": return HEADSET + '<path fill="none" stroke-width="2.4" d="M34 70Q36 83 60 80"/><rect x="56" y="77" width="9" height="5" rx="2" fill="url(#steel)"/>'
		"phones": return '<path fill="none" stroke-width="5" d="M37 54C33 -4 127 -4 123 54"/>' + pair(HEADSET) + BADGE
		"bunny": return pair(BUNNY)
		"bear": return pair(ROUND)
		"cat": return pair(EAR)
		"dragon": return pair(HORN) + GEM
		"ram": return pair(ROUND + '<path stroke="#54343b" stroke-width="4" d="M45 30Q38 15 34 24Q33 31 39 28" fill="none"/>')
		"deer": return pair(DEER)
		"elf": return pair('<path fill="@peach" stroke-width="1.8" d="M43 62L22 54Q25 70 42 72Z"/>' + GEM)
		"helmet": return HELMET
		"cap": return CAP
		"glasses": return GLASSES
		"goggles": return BAND + '<g transform="translate(-9 -32) scale(1.1 1)">' + GLASSES.replace('fill-opacity=".1"', 'fill-opacity=".85"').replace('stroke-width="1.6"','stroke-width="4"') + '</g>'
		"patch": return '<path fill="#ffdd9f" stroke="#c68970" d="M49 69L60 74L57 79L47 75Z"/>'
	return BADGE


const VETERANS := ["debt","bento","meat","parent","lim_marshal","leg_ironhammer","rare_greatsword","rare_nightpatrol","rare_sledge","std_wild"]
const CADETS := ["frog","beat","lim_dex","ep_blastrock","ep_thunderfox","rare_quantum","rare_hyena","rare_flamepupil","com_drillmaster","com_redsparrow","com_courier","com_watermirror","com_nightmechanic","com_shellcollector","com_firecharger","com_hillwatch","com_wolfpup","com_shieldtest","com_bannerboy"]
const SCOUTS := ["chaos","change","reverse","refill","chores","duvet","tea","peanut","key","first","material","leg_shark","ep_starmap","rare_tigercub","rare_reddeer","rare_snowferret","com_blasttrainee","com_minelamp","com_spiritcook","com_cheetah","com_herbgather","com_sheepseam","com_coldchain"]
const SUN := ["debt","guitar","bento","lim_marshal","lim_valkyrie","leg_ironhammer","leg_panther","ep_crimsonforge","ep_rivethunter","rare_tracker","rare_nightpatrol","rare_sledge","rare_greatsword"]
const EYES := {"kugong":"168ddd","lim_marshal":"da7e24","chaos":"cb30e0","lim_valkyrie":"eda932","lim_aegis":"ac3b43","algebra":"9951bb",
	"com_bannerboy":"607d9f","com_shellcollector":"58617d","com_hillwatch":"795033","rare_apothecary":"825985"}

const WORKWEAR := {
	"com_startailor":"eee2dc","rare_apothecary":"f5edfb","com_hillwatch":"446361",
	"debt":"6a7350","leg_ironhammer":"a94326","bento":"b78f54",
	"rare_sledge":"ffc52f","rare_greatsword":"84382e","meat":"b8362a",
	"rare_obsidian":"e4dbea","leg_skyeye":"c5af90","rare_quantum":"f4eefc",
	"leg_bulwark":"bf9847","tea":"d7f4f1","first":"477756",
	"ep_larkflute":"148474","leg_elixir":"e3e8d6","rare_moongame":"ded3e7",
	"com_blasttrainee":"b32347","rare_herbalist":"41716b",
	"rare_tigercub":"eaa432","peanut":"ca662b","com_cheetah":"e4b02a",
	"com_coldchain":"e9e3f4","com_runescribe":"ede2c8","com_bannerboy":"e5eaf2",
	"com_spiritcook":"c95444","rare_windblade":"49795c","com_nightmechanic":"6e6371",
	"beat":"e57724","rare_hyena":"5f4139","com_scribe":"dfded6","chores":"ad453d"
}
const MANNERS := {
	"kugong":"sight","lim_marshal":"barrage","chaos":"radio",
	"algebra":"orrery","lim_aegis":"blade","lim_valkyrie":"race",
	"lim_whale":"scan","lim_pity":"frost","lim_checkin":"seal",
	"lim_dex":"drift","lim_endless":"concert","std_star":"tea",
	"std_magic":"sun","std_xian":"gust","std_wild":"box","std_iron":"medal"
}
const MOUTHS := {
	"grit":"""<path d="M-7 1Q0 -6 7 0L6 3Q0 1 -6 4Z" fill="#fff8ee" stroke="#632137" stroke-width="1.2"/><path stroke="#b15f62" d="M-5 1L4 0"/>""",
	"shout":"""<path d="M-6 -1Q0 -2 6 -3Q5 5 1 5Q-4 5 -6 -1Z" fill="#77213c" stroke="#542037" stroke-width=".9"/><path fill="#f18589" stroke="none" d="M-3 2Q1 0 4 2Q0 7 -3 2Z"/>""",
	"radio":"""<path d="M-6 -1Q0 -2 6 -3Q5 5 1 5Q-4 5 -6 -1Z" fill="#77213c" stroke="#542037" stroke-width=".9"/><path fill="#f18589" stroke="none" d="M-3 2Q1 0 4 2Q0 7 -3 2Z"/><path fill="white" stroke="none" d="M1 -2L5 -2L3 1Z"/>""",
	"grin":"""<path d="M-9 1Q4 1 11 -4Q3 7 -9 1Z" fill="#fff8eb" stroke="#4c1427" stroke-width="1.1"/>""",
	"smirk":"""<path fill="none" stroke="#652939" stroke-width="1.35" d="M-6 1Q0 3 6 -1"/>""",
	"resolve":"""<path fill="none" stroke="#67333b" stroke-width="1.4" d="M-5 .6Q0 -1 6 0"/>"""
}
const HAIR := {"long":LONG,"twin":TWIN,"buns":BUN,"braid":BRAID,"pony":TWIN+BUN,"topknot":'<g transform="translate(32 -9)">'+BUN+'</g>',"bob":'<path fill="url(#hair)" stroke-width="2.5" d="M42 36Q36 66 30 78L38 76L33 84L58 90L58 40Z"/>'}
const GESTURE := {
	"salute":"""<path fill="url(#glove)" stroke-width="1.6" d="M-9 0L-5 -6L10 -13Q13 -13 12 -10L5 -5L11 -7Q13 -5 10 -3L6 0L9 1Q10 3 7 4L-2 8Z"/><path fill="none" stroke="#998ca4" d="M-3 -3L9 -10M-1 0L8 -4M1 2L6 1"/><path fill="@coat" d="M-10 1L-2 9L-6 12L-13 4Z"/>""",
	"peace":"""<path fill="url(#glove)" stroke-width="1.8" d="M-8 2L-6 -3L-8 -15Q-6 -18 -4 -15L-1 -5L4 -15Q7 -18 8 -14L5 -3Q11 -2 8 5L3 10L-4 9Z"/><path fill="@accent" stroke="none" d="M-7 -13L-5 -13L-4 -10L-6 -10ZM5 -13L7 -12L6 -10L4 -11Z"/><path fill="none" stroke="#887ba6" d="M5 -2L1 1L4 5M-6 2L0 1"/>""",
	"point":"""<path fill="url(#glove)" stroke-width="1.7" d="M-8 4L-6 -3L-16 -11Q-17 -14 -13 -14L1 -7L7 -6L10 -1L6 6L-1 10Z"/><path stroke="@glint" d="M-14 -12L-9 -9"/><path fill="none" stroke="#8c8396" d="M-2 -5L1 0L6 1M-5 0L-1 5"/>"""
}

static func _profile(id:String, male:bool) -> String:
	if id in VETERANS: return "veteran"
	if id in CADETS: return "cadet"
	if id in SCOUTS: return "scout"
	return "captain" if male else "officer"

static func _colors(id:String, spec:PackedStringArray, accent:Color, costume:Dictionary) -> Dictionary:
	var hair := Color.from_string(spec[0],Color("#493645"))
	var iris := Color.from_string(EYES.get(id,""),accent)
	var coat := Color.from_string(WORKWEAR.get(id,""),accent.lerp(Color("#21213c"),.34))
	var dark := id in SUN
	if id in ["kugong","assistant","std_magic","algebra","std_xian","rare_holyshield","rare_nano","change"]:
		coat=Color("#f2eafa")
	elif id=="lim_marshal":
		coat=Color("#9f2e32")
	elif id=="chaos":
		coat=Color("#7627ad")
		accent=Color("#2be6f1")
	if not costume.is_empty():
		coat=Color(costume.dye)
		accent=Color(costume.color)
	var shade := coat.lerp(Color("#211b36"),.7)
	var low := hair.lerp(Color("#29173b"),.39)
	return {
		"hair":hair,"shine":hair.lerp(Color("#fff5ee"),.49),"low":low,"deep":low.lerp(Color("#160f27"),.56),
		"tip":Color("#c352ef") if id=="chaos" else hair.lerp(accent,.29),
		"accent":accent, "glint":accent.lightened(.59),"iris":iris,"pupil":iris.lerp(Color("#130d29"),.84),
		"coat":coat, "light":coat.lightened(.34), "shade":shade, "trim":Color("#20213e") if coat.v>.81 else shade,
		"face":Color("#ffbf87") if dark else Color("#fff2df"),
		"peach":Color("#eb8c5e") if dark else Color("#ffd5c5"),
		"blush":Color("#974539") if dark else Color("#e4888b")
	}

static func _eye(kind:String) -> String:
	var retinal := IRIS
	match kind:
		"veteran": retinal=GAZE
		"scout": retinal='<g transform="scale(1.1 1.23)">'+IRIS+'</g>'
		"officer": retinal='<g transform="translate(0 1) scale(1 .94)">'+IRIS+'</g>'
		"captain": retinal='<g transform="scale(.95 .86)">'+IRIS+'</g>'
		"cadet": retinal='<g transform="scale(1 .98)">'+IRIS+'</g>'
	return '<path fill="#fffbff" stroke="#632d47" stroke-width=".85" d="%s"/>%s<path fill="#29162c" stroke="#231528" stroke-width=".85" d="%s"/>'%[EYE_LID[kind],retinal,LASHES[kind]]

static func _face(id:String,kind:String) -> String:
	var outline: String=JAW[kind]
	var shadow: String='<path fill="@blush" opacity=".32" stroke="none" d="M44 54L55 31L87 24L110 36L115 54L106 48L100 51L91 43L89 54L84 49L82 58L70 48L58 55L61 49L50 58Z"/>'
	if kind=="veteran":
		shadow=STUBBLE
	elif kind=="captain" or kind=="cadet":
		shadow+='<path fill="@blush" stroke="none" d="M80 64L77 69L82 70Z"/>'
	else:
		shadow+=CHEEKS
	if id=="lim_marshal":
		shadow+=SUITS.SCAR
	return HEAD_BASE + '<path fill="url(#skin)" stroke-width="2.05" d="'+outline+'"/>' + shadow

static func _wardrobe(id:String, cut:String, gear:String, faction:String, dressed:bool) -> Dictionary:
	var hair := SHORT if cut in ["short","sweep"] else FRINGE
	if cut=="sweep": hair='<g transform="translate(160 0) scale(-1 1)">'+hair+'</g>'
	if id in ["guitar","read","ep_silverblade","ep_alchemy","ep_rivethunter","rare_apothecary","com_startailor","com_nightwatch","com_courier","com_bannerboy"]:
		hair=SUITS.SIDES
	if id in ["wind","clause","leg_elixir","leg_cinnabar","leg_bulwark","leg_reddrake","ep_larkflute","ep_nightcrow","ep_hymn","rare_diviner","rare_moongame","com_scribe","com_runescribe"]:
		hair=SUITS.PARTED
	var headpiece := accessory(gear)
	var tail:String=HAIR.get(cut,"")
	if gear=="bear":
		tail+=ROUND
		headpiece=""
	var jacket:String=SUIT + PIN[faction]
	var extra:={}
	if id in ["assistant","leg_shark","lim_dex","rare_icicle","rare_herbalist","rare_nano","rare_runeboard","com_blackcat","com_coldchain"]: extra.lock=SUITS.COMET
	match id:
		"bento":
			headpiece=SUITS.WELDER
			jacket+=SUITS.SCARF
		"leg_ironhammer":
			hair=SUITS.SIDES
			jacket=SUITS.GREATCOAT
		"rare_tigercub":
			headpiece=pair(SUITS.CUB_EAR)+SUITS.CUB_STRIPES
			jacket=SUITS.RACER
		"reverse":
			hair=SUITS.PARTED
			extra.lock=SUITS.COMET.replace("url(#hair)","#ffefd5").replace("@low","#c99478")
		"tea":
			headpiece=pair(SUITS.JASMINE)
			jacket=SUITS.COLLAR
		"first":
			hair=SUITS.PARTED
			headpiece=""
			jacket+=SUITS.SCARF
		"rare_herbalist":
			headpiece=SUITS.JASMINE
			tail=BRAID
		"com_talisman":
			headpiece=SUITS.INK_SLIP
		"leg_cinnabar":
			headpiece=SUITS.SWORD_PIN+LEAF
			jacket+=SUITS.SCARF
		"leg_skyeye":
			hair=SUITS.SIDES
			headpiece=SUITS.SPOTTER
			jacket+=SUITS.SCARF
		"rare_obsidian","leg_bulwark":
			headpiece=""
			jacket=SUITS.TACTICAL
		"rare_sledge","meat","ep_crimsonforge":
			hair=SUITS.SIDES
			headpiece=SUITS.TIES+BAND
			jacket=SUITS.RACER
		"rare_greatsword":
			headpiece=BAND+BADGE
			jacket=SUITS.GREATCOAT
		"com_cheetah":
			headpiece=SUITS.GOGGLES
			jacket=SUITS.RACER
		"peanut":
			hair=SUITS.PARTED
			jacket+=SUITS.SCARF
		"eye":
			headpiece=SUITS.CYBER
		"rare_nano":
			headpiece=GLASSES
			tail=SUITS.WAVES
		"late":
			tail=SUITS.WAVES
			headpiece+=SUITS.ORBIT
			extra.lock=SUITS.COMET
		"key":
			headpiece+=GEM
			tail=BRAID
			hair=SUITS.PARTED
		"debt":
			jacket+=SUITS.AMMO_BELT
		"rare_nightpatrol":
			hair=SUITS.SIDES
			headpiece=SUITS.CYBER
			jacket=SUITS.TACTICAL
		"rare_windblade":
			hair=SUITS.PARTED
			headpiece=""
			tail=SUITS.WAVES
			jacket+=SUITS.FUR
		"beat":
			hair=SUITS.SIDES
			jacket=SUITS.RACER
		"rare_hyena":
			headpiece=accessory("patch")
			jacket+=SUITS.FUR
		"com_nightmechanic":
			hair=SUITS.SIDES
			headpiece=SUITS.GOGGLES
		"com_firecharger","com_shieldtest":
			jacket=SUITS.TACTICAL
		"chores":
			headpiece+=LEAF
			jacket=SUITS.COLLAR
		"com_spiritcook":
			headpiece=SUITS.TIES+BAND
			hair=SUITS.PARTED
			jacket+=SUITS.SCARF
		"com_shellcollector":
			extra.lock=SUITS.COMET
			jacket=SUIT+SUITS.SHELL_RACK
			for i in 5:
				jacket+='<g transform="translate(%d %d) rotate(-5) scale(.86 1)">%s</g>'%[65+i*7,100-i,SUITS.CASE]
		"com_bannerboy":
			extra.pennant=SUITS.PENNANT
			hair=SUITS.PARTED
			jacket=SUITS.COLLAR
		"com_hillwatch":
			jacket=SUITS.COLLAR
			extra.leaf=SUITS.BLADE
		"rare_apothecary":
			extra.phial=SUITS.PHIAL
		"com_startailor":
			hair=SUITS.PARTED
			tail=SUITS.GOLD_CURLS
			jacket=SUIT+SUITS.TAPE
		"com_blasttrainee","ep_rivethunter","com_courier":
			jacket+=SUITS.SCARF
		"leg_elixir":
			tail=SUITS.WAVES
			extra.lock=SUITS.COMET
		"rare_quantum","rare_moongame":
			jacket=SUITS.COLLAR
		"kugong":
			hair=SUITS.OFFICER
			headpiece=SUITS.ORBIT if dressed else SUITS.WING
			tail=SUITS.WAVES
			extra.lock=SUITS.LOCK
			extra.drop=GEM
			extra.lens=SUITS.LENS
			jacket=SUITS.COLLAR
		"lim_marshal":
			hair=SUITS.COMMANDER
			headpiece=""
			jacket=SUITS.GREATCOAT + (SUITS.FLEET if dressed else SUITS.AMMO_BELT)
		"chaos":
			hair=SUITS.RADIO
			tail=SUITS.TAIL
			headpiece=SUITS.HEADPHONES+pair(SUITS.EARPIECE)
			jacket=SUITS.HOOD
			extra.lock=SUITS.LOCK
		"algebra":
			hair=SUITS.PARTED
			headpiece=(SUITS.FROST if dressed else SUITS.TIARA)+pair(GEM)
			tail=SUITS.WAVES
			jacket=SUITS.COLLAR+(SUITS.FUR if dressed else "")
		"lim_aegis":
			hair=SUITS.PARTED
			headpiece=SUITS.SWORD_PIN+(SUITS.MAPLE if dressed else "")+GEM
			tail=SUITS.WAVES
			jacket+=SUITS.SCARF
		"lim_valkyrie":
			extra.lock=SUITS.COMET
			tail=SUITS.WAVES
			jacket=SUITS.RACER
			if dressed: headpiece+=SUITS.GOGGLES
		"lim_whale":
			hair=SUITS.SIDES
			headpiece=SUITS.CYBER
			jacket=SUITS.TACTICAL
		"lim_pity":
			hair=SUITS.PARTED
			headpiece=WITCH+SUITS.SUNBURST+SUITS.ORBIT
			tail=SUITS.WAVES
			jacket+=SUITS.FUR
		"lim_checkin":
			hair=SUITS.PARTED
			tail=SUITS.WAVES
			headpiece=SUITS.SWORD_PIN
			jacket=SUITS.TACTICAL+SUITS.SCARF
		"lim_dex":
			hair=SUITS.SIDES
			headpiece+=SUITS.GOGGLES.replace("#2751a2","#b96610")
			jacket=SUITS.RACER
			extra.lock=SUITS.COMET
		"lim_endless":
			hair=SUITS.PARTED
			tail=SUITS.WAVES
			jacket=SUITS.TACTICAL+SUITS.AMMO_BELT
			headpiece=SUITS.PEAK+SUITS.GOGGLES
			extra.mic=SUITS.STUDIO_MIC
		"std_star":
			hair=SUITS.COMMANDER
			headpiece=""
			jacket=SUITS.TACTICAL+SUITS.FLEET
			extra.cup=SUITS.CUP
		"std_magic":
			hair=SUITS.PARTED
			tail=SUITS.WAVES
			headpiece=SUITS.TIARA+SUITS.SUNBURST
			jacket=SUITS.COLLAR
		"std_xian":
			hair=SUITS.PARTED
			extra.lock=SUITS.COMET
			headpiece=""
			jacket=SUITS.TACTICAL+SUITS.FUR
		"std_wild":
			hair=SUITS.COMMANDER
			headpiece+=pair(SUITS.WHISKERS)
			jacket+=SUITS.FUR
		"std_iron":
			hair=SUITS.PARTED
			tail=SUITS.WAVES
			headpiece=SUITS.MASQUERADE+GEM
			jacket=SUITS.GREATCOAT+SUITS.FLEET
	extra.tail=tail
	extra.front=hair+headpiece
	extra.suit=jacket
	return extra


const PARTS := {
	"tail":Rect2(0,0,98,128), "front":Rect2(4,-2,152,100),
	"seat":Rect2(6,54,148,104), "face":Rect2(26,5,108,92),
	"suit":Rect2(16,69,128,66), "lock":Rect2(42,8,56,64),
	"leg":Rect2(52,109,30,50),
	"upper":Rect2(-11,-11,22,42),"cuff":Rect2(-11,-10,22,36),
	"lever":Rect2(-10,-32,20,38),"salute":Rect2(-16,-16,32,32),
	"peace":Rect2(-12,-19,24,32), "point":Rect2(-19,-17,32,30),
	"drop":Rect2(32,73,16,24), "hand":Rect2(-12,-12,26,26),
	"lens":Rect2(-25,-14,44,28), "eye":Rect2(-17,-14,32,26),
	"mic":Rect2(-11,-24,22,36), "cup":Rect2(-12,-17,31,20),
	"brow":Rect2(-15,-8,28,15), "grit":Rect2(-9,-6,18,12),
	"grin":Rect2(-12,-6,26,12),"shout":Rect2(-8,-6,16,14),
	"resolve":Rect2(-8,-4,16,8), "smirk":Rect2(-8,-4,16,10),
	"pennant":Rect2(-3,-3,26,37), "leaf":Rect2(-3,-15,32,19), "phial":Rect2(-10,-19,20,29)
}
const W := 400
const GUTTER := 4
const SCALE := 2
const KEEP := 4
static var _recent:Dictionary={}

static func _bake(parts:Dictionary,palette:Dictionary) -> Dictionary:
	var positions:={}
	var cursor:=Vector2(GUTTER,GUTTER)
	var line_height:=0.
	var paths:=""
	for label:String in PARTS:
		if not parts.has(label) or parts[label].is_empty(): continue
		var rect:Rect2=PARTS[label]
		if cursor.x+rect.size.x+GUTTER>W:
			cursor=Vector2(GUTTER,cursor.y+line_height+GUTTER)
			line_height=0.
		positions[label]=Rect2(cursor,rect.size)
		var origin:=cursor-rect.position
		paths+='<g transform="translate(%d %d)">%s</g>'%[origin.x,origin.y,parts[label]]
		line_height=maxf(line_height,rect.size.y)
		cursor.x+=rect.size.x+GUTTER
	var h:=int(cursor.y+line_height+GUTTER)
	var svg:='<svg width="%d" height="%d" viewBox="0 0 %d %d" xmlns="http://www.w3.org/2000/svg">'%[W,h,W,h]
	svg+=DEFS+'<g stroke="#19152b" stroke-linejoin="round" stroke-linecap="round">'+paths+'</g></svg>'
	for slot:String in palette:
		svg=svg.replace("@"+slot,"#"+(palette[slot] as Color).to_html(false))
	var bitmap:=Image.new()
	if bitmap.load_svg_from_string(svg,SCALE)!=OK:
		push_error("Unable to rasterise cockpit sheet")
		return {}
	bitmap.generate_mipmaps()
	var sheet:=ImageTexture.create_from_image(bitmap)
	var art:={}
	for label:String in positions:
		var region:Rect2=positions[label]
		var tile:=AtlasTexture.new()
		tile.atlas=sheet
		tile.region=Rect2(region.position*SCALE,region.size*SCALE)
		tile.filter_clip=true
		art[label]=tile
	return art

static func make(pilot:Dictionary,costume:Dictionary={}) -> Dictionary:
	var id:=str(pilot.get("id",""))
	var spec:=str(LOOKS.get(id,"4a3a52 bob badge")).split(" ")
	var accent:=Color.from_string(str(pilot.get("color","#55cfff")),Color.SKY_BLUE)
	var faction:=str(pilot.get("faction","star"))
	if not PANEL.has(faction): faction="star"
	var kind:=_profile(id,pilot.get("sex","女")=="男")
	var key:=[id,accent,faction,kind,costume.get("dye",""),costume.get("color","")]
	if _recent.has(key):
		var previous:Dictionary=_recent[key]
		_recent.erase(key)
		_recent[key]=previous
		return previous
	var palette:=_colors(id,spec,accent,costume)
	var pieces:=_wardrobe(id,spec[1],spec[2],faction,not costume.is_empty())
	pieces.seat=SEAT+pair(STRUT+PANEL[faction])
	pieces.leg=LEG
	pieces.hand=HAND
	pieces.upper=UPPER
	pieces.cuff=CUFF
	pieces.lever=LEVER
	pieces.eye=_eye(kind)
	pieces.face=_face(id,kind)
	pieces.brow='<path stroke="none" fill="@deep" d="M-12 1L-6 -2L10 1L10 2L-6 -.4Z"/>'
	if kind=="captain": pieces.brow='<path stroke="none" fill="@deep" d="M-13 1L-8 -3L11 1L10 3L-8 -.5Z"/>'
	if kind=="veteran": pieces.brow='<path stroke="#291829" stroke-width=".6" fill="#26182b" d="M-13 0L-7 -4L10 0L11 4L-7 0Z"/>'
	pieces.merge(MOUTHS)
	if id=="chaos": pieces.shout=MOUTHS.radio
	pieces.merge(GESTURE)
	var art:=_bake(pieces,palette)
	if art.is_empty(): return {}
	art.merge({"accent":palette.accent,"coat":palette.coat,
		"profile":kind,"manner":MANNERS.get(id,faction),"faction":faction,
		"cut":spec[1]})
	if _recent.size()>=KEEP: _recent.erase(_recent.keys().front())
	_recent[key]=art
	return art
