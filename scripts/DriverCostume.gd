extends RefCounted


const OFFICER := """
<path fill="url(#hair)" stroke-width="2" d="M39 70Q30 59 34 38Q36 17 61 12Q83 3 102 16Q131 26 123 56L129 64L123 64Q124 72 111 79Q117 72 116 67L109 72Q119 60 111 42Q97 35 91 27Q94 42 87 52L80 48L72 58L70 47L55 41Q55 56 50 63L49 57Q46 67 59 74Q42 73 39 62Z"/>
<path fill="@low" stroke="none" d="M116 31Q126 41 119 56L126 61L120 60L118 69L116 53L112 64Q116 55 111 42L96 31L104 33L101 28L109 34Z M36 40Q37 66 53 72L46 58L43 63L41 50L39 55Z"/>
<path fill="@shine" stroke="none" d="M38 42Q34 22 68 12L78 14Q55 13 41 32L51 28ZM86 12Q104 11 118 34Q108 23 103 24L106 29L95 23L103 33L93 24L89 18Z"/>
<path fill="url(#hair)" stroke-width="1.4" d="M83 19C73 7 45 20 37 39Q33 46 22 47Q40 50 50 39L46 48Q61 47 69 35L64 46Q76 42 83 19Z"/>
<path fill="@low" stroke="none" d="M34 46Q45 42 58 26L52 39L47 43L50 39ZM48 47Q65 38 70 27L68 35L73 33L66 44L69 35L58 45Z"/>
<path fill="none" stroke="@low" stroke-width="1" d="M45 37Q58 17 78 18M58 35Q66 17 81 19M85 16Q90 9 102 18M86 16Q103 22 112 35M97 20Q114 29 115 38M42 42Q36 56 47 65"/>
<path fill="#fffdf8" opacity=".91" stroke="none" d="M37 39L43 30L51 24L47 30L51 29L48 33L44 34L43 37ZM56 32L61 26L66 23L64 28L59 31L58 34ZM94 22L98 23L103 28L98 26L100 30L96 27ZM107 27L112 29L116 34L111 32Z"/>
<path fill="none" stroke="@shine" stroke-width="1.8" d="M38 56Q29 39 43 25M50 23Q65 7 82 14"/>
<path fill="url(#hair)" stroke-width="1.3" d="M83 17C83 0 47 7 38 20C43 5 82 -2 86 13L89 17Z"/>
<path fill="#fffdf7" stroke="none" d="M43 15Q60 2 76 8Q61 7 43 15Z"/>
"""
const LOCK := """
<path fill="url(#hair)" stroke-width="1.45" d="M84 17Q94 27 86 52L85 40L81 51L87 67Q72 60 68 44Q60 53 47 48Q65 48 68 31Q73 14 84 17Z"/>
<path fill="@low" stroke="none" d="M84 21Q83 43 76 46L82 35L78 53L82 59Q72 53 71 41Q64 48 56 49Q64 49 68 43L70 34L71 39Q74 25 84 21Z"/>
<path fill="@hair" stroke="none" d="M73 42Q75 29 82 24L77 38L80 34L78 41Z"/>
<path fill="#fffdf6" stroke="none" d="M68 37L70 30L74 26L72 34L76 31L73 38L70 39L68 43ZM82 31L85 26L85 33L81 38Z"/>
<path fill="none" stroke="@low" stroke-width=".9" d="M81 19Q70 22 66 39M77 57Q73 53 73 46"/>
"""
const WING := """
<path fill="#273555" stroke-width="1.8" d="M111 47L104 15L111 19L111 7L121 24L132 13L129 29L138 26L129 41L121 44L124 49L115 53Z"/>
<path fill="url(#gold)" d="M115 38L108 21L115 25L113 13L118 25ZM114 42L123 26L129 19L125 35ZM117 46L133 30L130 38L124 43Z"/>
<path fill="@accent" stroke="none" d="M115 30L115 19L118 25ZM118 37L127 24L124 33ZM123 41L131 34L128 39Z"/>
<path fill="url(#gold)" d="M108 41L115 36L122 42L116 51Z"/>
<path fill="@iris" stroke="white" stroke-width=".8" d="M111 42L115 38L119 43L116 48Z"/>
<path fill="#ecfcff" stroke="none" d="M115 38L114 44L111 42M123 28L127 23L126 27L122 31Z"/>
"""
const LENS := """
<path fill="#71e5fa" fill-opacity=".17" stroke="#29294a" stroke-width="2.6" d="M-19 -7Q-20 -10 -15 -10L9 -8L15 -5L10 7Q-2 12 -14 8Z"/>
<path fill="none" stroke="@accent" stroke-width="1.55" d="M-19 -7Q-20 -10 -15 -10L9 -8L15 -5L10 7Q-2 12 -14 8Z"/>
<path fill="white" stroke="none" opacity=".73" d="M-17 -8L-11 -9L-16 -3L-14 3L-6 -8L-4 -8L-13 5ZM6 7L11 2L9 6Z"/>
<path fill="none" stroke="white" stroke-width="1" d="M-16 -9L-4 -8M1 9L8 7"/>
<path fill="url(#gold)" stroke-width="1.3" d="M-22 -8H-17L-16 -2L-21 0Z"/>
"""
const WAVES := """
<path fill="url(#hair)" stroke-width="2" d="M67 15Q44 12 33 35C28 46 13 48 14 63C13 75 24 72 27 66Q17 70 22 62Q29 56 31 56C33 73 4 81 12 98L16 91Q19 104 39 111L36 119Q50 122 57 112L70 98Z"/>
<path fill="@deep" stroke="none" d="M38 35Q39 75 22 85Q18 104 36 109L32 98L50 89L44 111L39 117L54 113L65 86Z"/>
<path fill="url(#hair)" stroke-width="1.4" d="M44 49C49 93 11 73 13 106C7 85 30 87 24 66L21 77Q16 63 37 46Z"/>
<path fill="url(#hair)" stroke-width="1.2" d="M52 67C47 94 12 88 26 110Q19 86 47 97L60 84L59 105Q39 118 35 98Q41 110 53 98Z"/>
<path fill="@low" stroke="none" d="M30 62Q34 74 20 89L35 79Q23 90 17 92L36 78L44 54Q29 68 29 78Z"/>
<path stroke="@shine" stroke-width="1.6" fill="none" d="M19 61Q44 29 42 31M28 78Q34 73 37 60M15 87Q4 94 8 103M29 101Q25 92 39 90"/>
<path fill="white" stroke="none" opacity=".87" d="M26 61L30 54L36 50L34 58L31 59L29 65ZM24 84L33 78L29 84L21 88ZM29 93L36 90L31 94Z"/>
"""

const COMMANDER := """
<path fill="url(#hair)" stroke-width="2.15" d="M37 64Q29 55 32 45L25 48L29 41L21 41L30 35L27 33L35 29Q24 18 35 9Q35 17 42 17L44 7Q49 16 54 14L63 4L65 10Q79 3 91 9L105 5L101 10Q116 12 126 9L121 16Q132 20 136 18L129 26L137 32L132 33L140 41L129 41L133 50L126 48L123 62L115 65L111 42L105 35L110 35L99 25L101 28L93 24L95 28Q83 24 69 34L66 38L58 34L45 38L42 59Z"/>
<path fill="@deep" stroke="none" d="M29 37L40 25L43 30L56 30L46 35L50 32L35 39L42 41L36 59L34 49L37 39ZM69 34Q76 20 97 18L82 24L96 21Q111 23 119 31L107 28L117 36L111 35L122 47L116 59L109 39L114 38L104 33L108 33L96 23Z"/>
<path fill="#b6aeb4" stroke="none" d="M41 32L27 40L33 40L30 45L38 42L35 53L38 58L46 37L55 33ZM108 29Q121 26 132 38L119 34L129 44L121 42L122 54L116 61L113 44L108 39L115 40L103 32L115 34Z"/>
<path fill="#fff6e9" stroke="none" d="M110 32Q114 29 124 35L116 33L124 40L115 36L118 46L114 40L116 41L108 35L116 37ZM32 40L39 35L44 35L36 39L42 38L36 48L38 40Z"/>
<path fill="url(#hair)" stroke-width="1.2" d="M69 37Q41 31 43 15Q47 22 52 21Q54 11 66 7L63 14L75 10Q88 13 104 7Q100 13 95 14Q111 13 121 11L115 17L128 19Q104 19 93 23Q77 25 69 37Z"/>
<path fill="@deep" stroke="none" d="M47 23L62 33L51 20L65 31Q56 18 64 11Q61 19 68 30Q69 16 81 15L76 21Q86 15 100 13Q85 18 79 23Q98 15 112 17L84 23L91 22L75 28L69 36Z"/>
<path fill="@shine" stroke="none" d="M36 15Q35 27 50 30L42 24L43 28ZM46 18Q47 26 61 31L57 26L55 26L52 20L52 24ZM59 14Q53 23 64 28L59 20ZM66 15L72 14L67 25L65 21ZM73 20L80 12L91 12L80 15ZM83 21L99 16L109 16L98 18ZM112 21Q121 20 130 27L124 26Z"/>
<path fill="#fff2d7" stroke="none" d="M36 19L39 23L39 26L43 28L37 26ZM47 21L53 25L52 27L49 26ZM57 17L58 22L55 21ZM67 15L69 14L67 19ZM78 14L84 13L80 15Z"/>
<path stroke="#fffbe1" stroke-width="1.05" fill="none" d="M31 26Q27 16 34 11M49 17Q52 11 62 7M66 12Q74 7 85 9M100 12Q114 14 121 11"/>
"""
const SCAR := """
<path fill="#873436" stroke="none" d="M90 31L103 55L100 56L112 76L104 56L106 55Z"/>
<path fill="#ffc69d" stroke="none" d="M91 31L106 54L104 56L112 76L105 56L108 54Z"/>
<path fill="#bc634c" stroke="none" d="M96 33L98 41L94 38ZM50 49Q66 45 78 51L72 47ZM72 42Q83 47 96 38Q91 44 82 45L77 49L79 45Z"/>
"""
const RADIO := """
<path fill="url(#hair)" stroke-width="2.1" d="M35 64L28 61Q32 59 32 47Q30 20 59 16Q76 10 85 15Q119 8 129 39L132 61L124 58Q128 72 115 80L119 69Q115 79 104 80Q115 74 111 49Q103 45 98 38L87 51L80 43L76 52L70 47L58 54L60 50L50 56Q45 74 60 79Q50 83 43 74L44 80Q31 72 35 64Z"/>
<path fill="@deep" stroke="none" d="M42 47Q33 59 45 70L44 65L51 74L47 64L50 54L61 45L57 53L69 44L75 50L77 37L83 43L96 29Q106 46 117 49L117 70L113 72Q118 55 109 49L99 40L93 50L83 47L78 52L71 49L57 56L60 51L52 59Q49 70 57 75Q46 75 42 68Z"/>
<path fill="url(#hair)" stroke-width="1.3" d="M75 19Q46 13 41 38L34 49L42 46L48 60L54 46L57 52L62 41L58 45Q70 39 75 19ZM84 20Q101 14 112 33L113 29Q116 43 133 47Q122 50 114 44L120 50Q110 52 103 45L91 34Z"/>
<path fill="none" stroke="@deep" stroke-width="1.3" d="M77 18Q64 20 62 37M52 47Q47 36 61 26M84 18Q94 19 102 35L114 45M109 48Q123 58 116 73"/>
<path fill="#855298" stroke="none" d="M44 49L40 56L39 64L41 61L47 72L43 60ZM58 24Q67 13 78 18ZM90 20Q101 17 108 30L101 25ZM103 34L109 36L115 43L109 41L108 39L105 40ZM46 33L51 29L50 33L56 30L49 39L46 38L42 41ZM118 56L120 61L116 70Z"/>
<path fill="#d38bdc" stroke="none" d="M52 31L56 28L54 33L50 34ZM107 36L111 38L112 40L109 39Z"/>
<path fill="none" stroke="url(#steel)" stroke-width="2.1" d="M50 28L59 46M46 41L62 32"/>
<path stroke="white" stroke-width=".9" d="M50 28L54 35M46 41L51 38"/>
"""

const TAIL := """
<path fill="url(#hair)" stroke-width="2.2" d="M59 25C55 3 33 3 23 20Q30 16 34 16Q5 30 14 57C18 68 6 67 9 87L15 80Q7 108 33 116L27 110Q55 117 48 85L46 47Q47 28 59 25Z"/>
<path fill="@deep" stroke="none" d="M52 25Q33 12 20 39L27 34C15 55 31 62 17 78Q25 76 27 69C16 91 29 104 43 93L42 61L32 66L35 39Z"/>
<path fill="url(#hair)" d="M41 22Q2 44 20 69C25 82 9 85 13 97Q18 111 32 109L25 103C51 111 56 90 39 68L38 78C20 69 26 31 41 22Z"/>
<path fill="@tip" stroke="none" d="M20 53C19 68 34 73 17 88C35 78 27 69 24 60ZM17 91Q18 107 34 106Q19 98 32 81L22 91L24 85ZM37 80Q52 91 35 101Q41 92 34 95L36 90L30 92Z"/>
<path stroke="#b276d5" stroke-width="1.35" fill="none" d="M50 17Q30 4 22 26M28 22Q6 35 14 58M24 58C5 77 4 91 15 86M17 96C6 108 21 113 26 109M35 102Q55 102 42 78"/>
<path fill="#ec89ff" stroke="none" d="M19 42L23 36L19 54L17 47ZM23 90L19 102L18 97ZM37 93L43 87L41 91Z"/>
<path fill="url(#coat)" stroke-width="2" d="M39 19L49 12L56 20L44 28Z"/>
<path fill="#fc9bff" stroke="none" d="M43 19L49 14L52 17L49 16Z"/>
"""
const HEADPHONES := """
<path fill="none" stroke-width="6.1" d="M33 59Q28 9 80 12Q132 9 127 59"/>
<path fill="none" stroke="url(#steel)" stroke-width="3.2" d="M33 59Q28 9 80 12Q132 9 127 59"/>
<path stroke="#e4d8f2" fill="none" d="M41 30Q51 12 73 13M102 16Q118 22 123 35"/>
<path fill="#702898" stroke-width="1.4" d="M31 31L46 31L37 45Z"/>
<path fill="none" stroke="#fbbfff" stroke-width="1.6" d="M34 33L43 33L37 41Z"/>
<path fill="none" stroke-width="3.5" d="M34 71Q33 87 61 82"/>
<path fill="none" stroke="#9ea3ca" stroke-width=".9" d="M35 70Q34 86 61 81"/>
<rect x="56" y="78.6" width="11" height="6" rx="3" fill="url(#steel)" stroke-width="1.7"/>
<path stroke="#f27bfc" stroke-width="1.6" d="M59 80L63 80"/>
"""
const EARPIECE := """
<path fill="#30273c" stroke-width="2.3" d="M32 41L44 45Q52 57 45 72L31 78Q17 73 20 56Z"/>
<ellipse cx="32" cy="59.5" rx="12.3" ry="18" fill="url(#steel)" stroke-width="1.8"/>
<ellipse cx="31" cy="60" rx="9.7" ry="14" fill="#161739" stroke="@accent" stroke-width="2"/>
<path fill="none" stroke="#f3b6ff" stroke-width="1.8" d="M23 60H26L28 54L31 66L33 52L36 62L38 60"/>
<path fill="white" stroke="none" d="M22 51Q24 44 32 45L27 48L25 48L24 52Z"/>
"""
const COLLAR := """
<path fill="#202642" stroke-width="2.4" d="M61 81Q49 94 31 103L39 127L66 120L91 124L119 129L131 104L97 80Z"/>
<path fill="url(#coat)" stroke="#cc943e" stroke-width="1.7" d="M67 99L60 113L52 132L33 107L41 107L28 103Q53 101 66 89ZM93 99L100 113L108 132L127 107L119 107L132 103Q107 101 94 89Z"/>
<path fill="@shade" stroke="none" d="M32 103L55 103L62 96L57 111L59 100L47 109ZM128 103L105 103L98 96L103 111L101 100L113 109Z"/>
<path fill="url(#coat)" stroke="url(#gold)" stroke-width="2.6" d="M67 100L62 91L53 85L68 81L80 99L92 81L107 85L98 91L93 100L100 112L93 118L67 118L60 112Z"/>
<path fill="@trim" d="M65 91L80 98L95 91L88 104L91 119H69L72 104Z"/>
<path fill="none" stroke="url(#gold)" stroke-width="1.4" d="M58 102Q80 120 102 102M80 98V118"/>
<path fill="url(#gold)" stroke-width=".9" d="M80 89L84 96L94 99L84 103L80 111L76 103L66 99L76 96Z"/>
<path fill="@accent" stroke="white" stroke-width=".8" d="M80 94L86 99L80 106L74 99Z"/>
<path fill="white" stroke="none" d="M80 94L79 100L74 99Z"/>
"""
const GREATCOAT := """
<path fill="url(#coat)" stroke-width="2.7" d="M32 84L50 74L110 74L128 84L121 89Q143 98 133 116L115 123L108 114L52 114L45 123L27 116Q17 98 39 89Z"/>
<path fill="#322639" stroke-width="2" d="M36 82L52 79L65 87L82 92L101 86L108 80L124 82Q106 92 101 122H59Q55 92 36 82Z"/>
<path fill="none" stroke="url(#gold)" stroke-width="1.75" d="M34 83Q51 84 59 107M126 83Q109 84 101 107M80 90V119M73 94H86M73 111H88"/>
<path fill="url(#coat)" stroke="url(#gold)" stroke-width="1.4" d="M58 100L44 97L52 113L61 117ZM102 100L116 97L108 113L99 117Z"/>
<path fill="#282438" stroke-width="2.2" d="M47 87Q26 83 23 101L45 98L51 94ZM113 87Q134 83 137 101L115 98L109 94Z"/>
<path fill="url(#gold)" stroke="none" d="M29 96L33 90L42 91L34 93ZM118 89L127 89L131 94L124 92L119 94L116 92L124 90ZM115 95L124 93L131 96L133 99L124 96L117 98Z"/>
"""
const AMMO_BELT := """
<path fill="#241d2d" stroke-width="1.5" d="M52 112L99 87L107 99L62 124Z"/>
<g transform="translate(62 117) rotate(-28)">
 <path fill="url(#gold)" stroke-width="1.1" d="M-2 -4Q0 -9 3 -4V6H-2ZM5 -4Q7 -9 10 -4V6H5ZM12 -4Q14 -9 17 -4V6H12ZM19 -4Q22 -9 24 -4V6H19ZM26 -4Q29 -9 31 -4V6H26ZM33 -4Q36 -9 38 -4V6H33ZM40 -4Q43 -9 45 -4V6H40Z"/>
 <path stroke="#ffdda1" stroke-width=".9" d="M-1 -3V2M6 -3V2M13 -3V2M20 -3V2M27 -3V2M34 -3V2M41 -3V2"/>
</g>
"""
const HOOD := """
<path fill="url(#coat)" stroke-width="2.2" d="M59 83L41 88L45 95Q22 107 38 122L64 117L69 126H91L96 117L122 122Q138 107 115 95L119 88L101 83Z"/>
<path fill="#e9ddfc" d="M50 95L37 103L34 113L39 117L43 105L57 99ZM110 95L123 103L126 113L121 117L117 105L103 99Z"/>
<path fill="#2c2039" stroke="url(#gold)" stroke-width="1.25" d="M55 86L61 93L69 100L65 122H95L91 100L99 93L105 86Z"/>
<path fill="@deep" stroke-width="1.5" d="M57 86L79 91L103 86L88 100H72Z"/>
<path fill="@accent" stroke-width=".65" d="M74 92H86V98H74Z"/>
<path stroke="#d9bcba" stroke-width="1.3" fill="none" d="M80 100V120M75 102H85V106H75ZM75 111H85V115H75Z"/>
<path fill="none" stroke="#e87bff" stroke-width="1.8" d="M42 90L56 97L65 106M118 90L104 97L95 106"/>
"""

const FLEET := """
<path fill="url(#gold)" stroke-width="1.3" d="M26 91Q40 84 49 89L51 102L45 98L43 103L39 98L35 103L31 99L26 103ZM134 91Q120 84 111 89L109 102L115 98L117 103L121 98L125 103L129 99L134 103Z"/>
<path fill="none" stroke="url(#gold)" stroke-width="1.7" d="M51 87Q63 103 80 98Q65 109 54 97M109 87Q97 103 80 98Q95 109 106 97"/>
<path fill="url(#gold)" d="M83 100H101V105H83ZM85 106L89 114L93 106L97 114L101 106Z"/>
<path stroke="@accent" stroke-width="2" d="M88 101L88 104M95 101L95 104"/>
"""
const FROST := """
<path fill="url(#steel)" stroke-width="1.6" d="M33 24L49 32L48 13L58 28L70 16L80 5L90 16L102 28L112 13L111 32L127 24L114 42L97 33L80 38L63 33L46 42Z"/>
<path fill="@accent" stroke="white" stroke-width="1.2" d="M80 11L88 24L80 36L72 24Z"/>
<path fill="#5c77bd" stroke="none" d="M80 11V25L88 24L80 36Z"/>
"""
const MAPLE := """
<path fill="url(#gold)" stroke-width="1.7" d="M42 35L27 27L36 41L31 47L44 48L47 60L55 50L66 52L60 41L65 35L52 36L48 23Z"/>
<path fill="#ce3832" stroke="#6d2240" stroke-width="1" d="M45 39L33 33L39 41L36 45L46 46L48 54L53 46L60 48L57 40L60 38L50 39L48 30Z"/>
<path fill="none" stroke="#fcd38f" stroke-width="1.1" d="M48 34L49 52M38 38L48 45L54 42"/>
"""
const GOGGLES := """
<path fill="#201c42" stroke-width="2.3" d="M39 32L65 25H95L121 32L113 48L92 44L80 38L68 44L47 48Z"/>
<path fill="#2751a2" stroke="@accent" stroke-width="1.6" d="M45 34L68 28L78 31L65 40L50 44ZM115 34L92 28L82 31L95 40L110 44Z"/>
<path fill="white" stroke="none" d="M51 34L58 32L53 41ZM58 40L64 31L66 30L60 39ZM95 32L101 33L104 40Z"/>
"""
const ORBIT := """
<path fill="none" stroke="url(#gold)" stroke-width="2.1" d="M101 14Q122 19 121 51Q134 37 130 18Q115 15 101 35Z"/>
<path fill="url(#gold)" stroke-width="1" d="M116 15L120 28L132 31L120 35L116 47L112 35L101 31L112 27Z"/>
<path fill="@coat" stroke="#fffbad" d="M116 24L121 31L116 39L111 31Z"/>
"""


const PARTED := """
<path fill="url(#hair)" stroke-width="2.1" d="M75 14C61 5 31 21 35 45L29 65L39 60Q34 82 55 86Q41 70 52 51Q67 47 75 32L78 42L80 34Q92 52 110 53L111 66L116 59Q119 76 105 84L114 81L111 87Q132 78 125 46L131 50Q125 9 92 10Z"/>
<path fill="@low" stroke="none" d="M47 44L59 33L52 44L62 37L72 21L66 39L73 31L75 24L77 36L78 25Q95 47 113 47Q102 46 98 38L110 44L92 26Q118 40 115 59L110 50Q90 47 79 32L75 37L74 31L64 43L52 49L45 65L53 80L46 76L41 62Z"/>
<path fill="none" stroke="@deep" stroke-width="1.05" d="M75 15Q61 15 54 33M80 16Q96 19 104 32M78 21Q90 35 96 40M52 35Q39 46 41 61M120 48Q128 75 111 86"/>
<path fill="@shine" stroke="none" d="M39 45Q42 16 70 14L61 17L54 23L65 18L56 28L51 26ZM81 15Q107 8 120 32L106 22L113 31L103 27L96 20L106 25ZM45 51L47 42L41 48L37 62ZM114 39L118 42L115 32L122 46L121 57Z"/>
<path fill="#fffdf4" opacity=".72" stroke="none" d="M44 33L53 24L53 28L57 27L52 32L49 30L43 38ZM59 28L66 26L58 32ZM93 23L97 23L100 27L96 26ZM101 24L111 26L117 34L111 31L109 32Z"/>
<path fill="url(#hair)" stroke-width="1.07" d="M79 17C68 28 66 48 44 54Q65 45 70 24ZM79 17Q94 28 96 56Q91 43 84 37L89 41Z"/>
"""
const SIDES := """
<path fill="url(#hair)" stroke-width="2.1" d="M44 64L34 53L26 54L36 42L29 43L36 27L32 24L48 19L46 13L67 15Q79 7 94 12Q110 8 122 23L118 22L134 37L127 36L134 53L124 49L117 65L114 51L106 55L109 47L102 49L94 33L94 41L84 31L67 52L69 42L56 55L57 47L48 51Z"/>
<path fill="@low" stroke="none" d="M39 32L55 24L45 34L58 31L44 45L57 42L67 32L58 48L73 36L73 42L88 22L82 37L90 28L92 32L92 25L110 43L103 38L107 46L99 41L93 31L91 35L84 30L69 48L72 39L55 52L61 42L48 49L43 58L42 45L35 52L41 36L35 40ZM104 25L125 41L119 39L128 48L116 45L118 53Z"/>
<path fill="none" stroke="@deep" d="M50 46L82 15L66 39L85 20M96 17L109 34M108 27L118 32"/>
<path fill="@shine" stroke="none" d="M39 29L46 22L63 19L58 22L69 20L58 29L60 25L48 33L51 27ZM73 17L85 13L93 14L78 21ZM98 14L112 17L116 23L106 20L117 32L106 26Z"/>
<path fill="white" opacity=".63" stroke="none" d="M46 26L52 24L47 29ZM61 21L67 20L61 25ZM97 18L104 18L110 24L104 22Z"/>
"""
const COMET := """
<path fill="url(#hair)" stroke-width="1.4" d="M78 14C64 24 71 40 50 61Q68 54 74 38L69 55Q89 34 84 16Z"/>
<path fill="@low" stroke="none" d="M64 50Q78 35 75 22L70 38L61 52ZM80 31L74 47L81 37Z"/>
<path fill="white" stroke="none" opacity=".68" d="M70 29L73 25L72 31L69 34ZM77 24L80 23L78 29Z"/>
"""
const TIARA := """
<path fill="none" stroke="#30223b" stroke-width="5" d="M33 34Q80 4 127 34"/>
<path fill="none" stroke="url(#gold)" stroke-width="3.3" d="M33 34Q80 4 127 34"/>
<path fill="url(#gold)" stroke-width="1.3" d="M51 23L64 23L67 15L74 20L80 13L86 20L93 15L96 23H109L95 28L90 24L80 36L70 24L65 28Z"/>
<path fill="@iris" stroke="white" d="M80 18L86 24L80 32L74 24Z"/>
<path fill="none" stroke="url(#gold)" stroke-width="1.1" d="M30 31Q45 55 66 27M130 31Q115 55 94 27"/>
"""
const SWORD_PIN := """
<path fill="@deep" stroke-width="2" d="M98 13C100 2 129 0 126 27L140 41L122 38L134 76L115 59L113 24Z"/>
<path fill="@accent" stroke-width="1.6" d="M118 20Q134 21 139 33L128 30L144 57Q130 50 125 33L127 51L117 35Z"/>
<path fill="url(#gold)" d="M98 19L137 12L139 16L107 22L125 34L115 37L110 24L97 28Z"/>
<circle cx="113" cy="20" r="5.2" fill="@iris" stroke="url(#gold)" stroke-width="1.7"/>
<path fill="none" stroke="#fffcdc" stroke-width="1.1" d="M110 20L112 17L115 18M125 19L131 23"/>
"""
const SCARF := """
<path fill="@shade" stroke-width="1.8" d="M41 88L65 96L106 83L117 100L95 109L81 108L107 122L87 121L72 110L41 119L53 105Z"/>
<path fill="url(#coat)" stroke="url(#gold)" stroke-width="1.7" d="M37 85L66 93L90 96L109 87L123 84L101 102L76 106L51 101Z"/>
<path fill="none" stroke="#fff8eb" opacity=".7" stroke-width="1.7" d="M56 96L69 100L94 100M76 102L55 108M95 108L81 106"/>
"""
const PEAK := """
<path fill="url(#coat)" stroke-width="2.1" d="M39 28L28 20Q37 10 72 9L111 10L128 20Q112 34 105 35L55 33Z"/>
<path fill="#20172e" stroke="url(#gold)" stroke-width="1.7" d="M42 27Q78 32 118 25L105 35Q77 49 42 27Z"/>
<path fill="none" stroke="url(#gold)" stroke-width="1.7" d="M35 21Q72 30 116 19"/>
<path fill="@glint" d="M103 14L116 9L112 17L120 21L104 26L100 20L88 20Z"/>
"""
const MASQUERADE := """
<path fill="@deep" stroke-width="2" d="M90 36Q92 3 110 6Q134 5 126 31Q145 37 140 43Z"/>
<path stroke="url(#gold)" stroke-width="1.3" fill="#412039" d="M103 28Q88 27 88 12Q97 14 103 19L108 8L112 18Q132 11 123 23L116 28L122 33L101 30Z"/>
<path fill="url(#gold)" d="M107 16L111 23L119 26L111 29L106 37L103 28L96 25L103 22Z"/>
<path fill="@accent" d="M107 21L111 26L107 31L103 26Z"/>
"""
const TACTICAL := """
<path fill="@trim" stroke-width="2.2" d="M20 99L46 75L59 85L80 98L106 81L119 77L140 99L116 108L105 99L95 123L65 122L55 99L45 110Z"/>
<path fill="url(#coat)" stroke="url(#gold)" stroke-width="1.5" d="M29 93L43 86L66 99L60 116L47 103L36 105ZM131 93L117 86L94 99L100 116L113 103L124 105Z"/>
<path fill="@accent" stroke-width="1.4" d="M39 85L48 92L57 91L49 98L35 92ZM121 85L112 92L103 91L111 98L125 92Z"/>
<path fill="none" stroke="url(#gold)" stroke-width="1.65" d="M61 90L73 99L80 120L87 99L99 90M73 101H87M76 109H84"/>
<path fill="url(#gold)" d="M80 91L85 98L80 104L75 98Z"/>
"""
const FUR := """
<path fill="url(#steel)" stroke-width="1.9" d="M48 78L41 85L44 89L31 93L39 98L35 104L50 102L49 107L62 104L72 111L80 108L88 111L99 103L111 107L110 102L125 104L121 98L129 93L116 89L119 85L112 78L102 89L80 96L58 89Z"/>
<path fill="@glint" stroke="none" d="M42 93L52 91L66 99L53 96L47 98ZM118 93L108 91L94 99L107 96L113 98Z"/>
<path fill="@iris" stroke="url(#gold)" stroke-width="2" d="M80 94L88 101L80 111L72 101Z"/>
"""
const CYBER := """
<path fill="@trim" stroke-width="1.8" d="M108 42L123 36L130 43L126 67L118 74L115 56L104 51Z"/>
<path fill="none" stroke="@accent" stroke-width="2" d="M116 48L122 43L125 46L122 62"/>
<path fill="url(#steel)" stroke-width="1.4" d="M122 42L131 17L133 32L128 52Z"/>
<path fill="@accent" fill-opacity=".15" stroke="@accent" stroke-width="1.1" d="M115 52L91 47L84 54L90 64L114 66Z"/>
"""
const RACER := """
<path fill="@trim" stroke-width="2" d="M30 90L48 78L58 84L81 98L107 80L119 83L130 102L119 96L99 115L80 120L60 113L44 98L29 102Z"/>
<path fill="url(#coat)" stroke-width="1.7" d="M42 83L71 98L79 117L60 106L41 87L46 95L32 101L29 94ZM119 82L110 99L86 116L91 99L114 87L105 90Z"/>
<path fill="none" stroke="@accent" stroke-width="1.8" d="M40 88L57 101L49 95L37 95L36 101M123 88L102 102L111 94L126 93M91 104L103 112L112 107"/>
<path stroke="#fff6d3" stroke-width="1.5" d="M67 101L75 110M78 97L85 95M87 102L96 96M114 96L117 101M117 94L120 99"/>
"""
const SUNBURST := """
<path fill="url(#gold)" stroke-width="1.5" d="M27 31L33 36L36 26L38 35L49 30L46 41L58 43L48 47L54 55L44 52L37 62L33 50L24 53L29 43L22 39L31 39Z"/>
<circle cx="38" cy="43" r="6.8" fill="@accent" stroke="#fff7e4" stroke-width="1.5"/>
<circle cx="36" cy="41" r="2.5" fill="white" stroke="none"/>
"""
const STUDIO_MIC := """
<path d="M-5 -15L-1 8L4 8L6 -15Z" fill="url(#steel)" stroke-width="1.5"/>
<circle cy="-14" r="8" fill="url(#steel)" stroke-width="1.5"/>
<path d="M-6 -17H6M-7 -14H7M-5 -11H5M-3 -20L-3 -9M0 -21V-8M3 -20V-9" stroke="#231f35" opacity=".69" stroke-width="1.3"/>
<path d="M-4 -6L4 -6" stroke="@accent" stroke-width="2"/>
"""


const WELDER := """
<path fill="url(#coat)" stroke-width="2.5" d="M29 35L36 14L63 6L103 8L124 16L132 37L120 48L108 41L48 43L40 49Z"/>
<path fill="url(#steel)" stroke-width="1.65" d="M29 32L43 27L51 32L41 46L27 43ZM131 32L117 27L109 32L119 46L133 43Z"/>
<path fill="#36282d" stroke-width="2" d="M45 12L107 9L117 15L112 39L47 43L41 36Z"/>
<path fill="#233d57" stroke="url(#brass)" stroke-width="2.3" d="M49 17L110 14L107 34L50 37Z"/>
<path fill="#5ef2eb" stroke="none" d="M51 19L75 17L56 35L52 35ZM64 34L82 17L88 16L70 34ZM86 32L101 16L108 16L105 22Z"/>
<path fill="white" stroke="none" d="M51 19L73 17L52 22ZM59 35L77 17L80 17L63 34Z"/>
<circle cx="36" cy="36" r="3" fill="url(#gold)"/><circle cx="124" cy="36" r="3" fill="url(#gold)"/>
"""
const CUB_EAR := """
<path fill="#43202c" stroke-width="2.4" d="M34 40C15 33 21 2 41 6C54 6 60 19 58 25L49 32Z"/>
<path fill="url(#hair)" stroke-width="1.2" d="M36 39C21 26 31 8 43 12Q56 14 57 26L44 28Z"/>
<path fill="#fff6d5" stroke="#522136" stroke-width="1.3" d="M36 32Q25 13 42 16L51 24L44 22L46 27L38 26L41 31Z"/>
<path fill="#3d1d2e" stroke="none" d="M37 41L59 31L45 42L38 46ZM38 45L51 44L42 50Z"/>
"""
const CUB_STRIPES := """
<path fill="#4a262f" stroke="none" d="M63 13L76 15L81 33L71 21ZM87 13L98 14L83 28ZM45 68L56 72L46 71ZM47 73L55 75L50 77ZM115 68L104 72L114 71ZM113 73L105 75L110 77Z"/>
"""
const SPOTTER := """
<path fill="url(#steel)" stroke-width="1.9" d="M125 38L109 44L101 57L111 64L127 59L134 46Z"/>
<circle cx="99" cy="60" r="15.8" fill="none" stroke-width="1.8"/>
<circle cx="99" cy="60" r="14" fill="none" stroke="url(#brass)" stroke-width="2.8"/>
<circle cx="99" cy="60" r="12.4" stroke="#ffdd81" stroke-width="1.5" fill="#ffae32" fill-opacity=".15"/>
<path stroke="#fff5b1" stroke-width="1.45" d="M99 47V53M86 60H92M99 67V73M106 60H112"/>
<path fill="white" opacity=".79" stroke="none" d="M90 56Q96 45 105 50L98 52L88 61Z"/>
"""
const INK_SLIP := """
<path fill="#b44138" stroke-width="2" d="M33 28L18 14L18 29L27 35L13 44L22 45L24 53L39 36L49 43L51 24Z"/>
<path fill="#ffdc77" stroke-width="1.7" d="M36 29L48 33L30 78L15 73Z"/>
<path stroke="#b73632" stroke-width="1.35" fill="none" d="M37 36L22 70L28 72L40 41L34 39M31 49L39 49L30 58L39 55L32 65L24 63"/>
<path stroke="url(#gold)" stroke-width="3" d="M19 35L56 15"/>
<circle cx="41" cy="31" r="6" fill="#942833" stroke="url(#gold)" stroke-width="2"/>
"""
const JASMINE := """
<path fill="#70cbaa" stroke-width="1.6" d="M30 28Q34 9 17 9Q18 23 30 28ZM33 31Q15 28 17 45Q29 45 33 31Z"/>
<path fill="none" stroke="#e4ffee" stroke-width="1.6" d="M29 39Q25 56 29 65M23 43Q18 56 21 61"/>
<path fill="#fffef1" stroke="#58455e" stroke-width="1.5" d="M32 22C25 8 47 11 42 24C58 17 55 39 41 33C51 47 28 50 33 35C19 44 18 21 32 22Z"/>
<circle cx="37" cy="29" r="5" stroke="#a06640" fill="url(#gold)"/>
<path fill="@accent" stroke="white" stroke-width="1.1" d="M29 59L32 65L29 73L26 65ZM20 55L23 61L20 67L17 61Z"/>
"""
const TIES := """
<path fill="@coat" stroke-width="1.8" d="M39 31Q24 18 12 31L22 32L18 39L32 38Q23 45 24 64L13 83L29 74L32 80L41 43Z"/>
<path fill="none" stroke="#fff3d0" stroke-width="1.4" d="M38 35L25 30M36 37Q33 61 25 68"/>
"""

const WHISKERS := """
<path fill="url(#hair)" stroke-width="1.4" d="M40 60L50 69L45 68L59 78L56 80L64 82L57 85L47 79L50 85L39 76L34 79L36 67Z"/>
<path fill="white" stroke="none" d="M40 65L52 77L44 73L47 79L38 75Z"/>
"""
const CUP := """
<path fill="none" stroke="url(#gold)" stroke-width="2.3" d="M7 -11Q19 -13 9 -5L7 -5"/>
<path d="M-10 -12Q-11 1 0 1Q9 1 9 -12Z" fill="@glint" stroke-width="1.6"/>
<ellipse cy="-12" rx="9.6" ry="2.5" fill="#652926" stroke="url(#gold)" stroke-width="1.35"/>
<path fill="none" stroke="url(#gold)" d="M-9 -8H8M-7 -1H6"/>
"""


const SHELL_RACK := """
<path fill="#3b2c34" stroke-width="1.85" d="M56 96L101 92L104 112L59 116Z"/>
<path stroke="#cf945d" stroke-width="1.3" d="M58 97L100 93M60 114L102 111"/>
"""
const CASE := """
<path fill="url(#gold)" stroke="#412432" stroke-width="1.2" d="M-3 0Q0 -2 3 0L3.4 12L3.8 13Q0 15 -3.8 13L-3.4 12Z"/>
<ellipse cx="0" cy="0" rx="3.1" ry="1.45" fill="#533225" stroke="#ffca64" stroke-width="1.1"/>
<path fill="none" stroke="#fff8bf" stroke-width="1.25" d="M-1.6 2L-1.5 9M-3 12L2.7 12"/>
"""
const FOCUS_RING := """
<path d="M48 62C37 63 49 96 35 90C29 87 30 75 35 69" stroke-width="3.35" fill="none"/>
<path d="M48 62C37 63 49 96 35 90C29 87 30 75 35 69" stroke="#f7be51" stroke-width="1.6" fill="none"/>
<circle cx="62" cy="62" r="14.4" fill="#a4eefb" fill-opacity=".11" stroke-width="3.7"/>
<circle cx="62" cy="62" r="14.4" stroke="url(#gold)" stroke-width="2.4" fill="none"/>
<path d="M50 63Q51 53 59 51L52 66ZM68 72L74 63Q75 69 68 72Z" fill="#fffbe4" stroke="none" opacity=".89"/>
<rect x="43" y="59" rx="1.6" width="6.5" height="6.5" fill="url(#gold)"/>
<circle cx="34" cy="69" r="3" fill="url(#gold)"/>
"""
const PHIAL := """
<path fill="#dcae6b" stroke-width="1.5" d="M-3 -16H3L2 -11H-2Z"/>
<path fill="#d7f6ff" stroke-width="1.65" d="M-4 -13H4V-10H3V-8C13 5 3 7 0 7S-13 5 -3 -8V-10H-4Z"/>
<path fill="#ff9719" stroke="#a25326" stroke-width="1" d="M-4 -3Q0 -1 4 -3Q9 6 0 5Q-9 5 -4 -3Z"/>
<path fill="none" stroke="#fff9d7" stroke-width="1.8" d="M-2 -6L-4 -1M-4 2L-2 3"/>
<circle cx="2" cy="1" r="1.15" stroke="none" fill="#fff68e"/>
"""
const TAPE := """
<path d="M60 85Q59 101 68 118L75 115L69 85ZM92 84L85 112L92 115L101 85Z" fill="#fcd358" stroke-width="1.6"/>
<path fill="none" stroke="#78452b" stroke-width="1.3" d="M61 94L65 93M62 98L64 97M63 102L67 101M64 106L66 105M66 110L70 108M97 94L93 93M96 98L94 97M95 102L91 101M94 106L92 105M93 110L89 108"/>
<path fill="#c68145" d="M85 111L93 113L92 116L84 114ZM66 116L74 113L75 116L68 119Z"/>
<path stroke-width="1" fill="#e6ebff" d="M75 97L84 110L82 111L76 102ZM85 97L78 111L76 110L81 100Z"/>
<circle cx="77" cy="111" r="2.5" fill="none" stroke="#ffcf61" stroke-width="1.65"/>
<circle cx="83" cy="111" r="2.5" fill="none" stroke="#ffcf61" stroke-width="1.65"/>
<circle cx="80" cy="105" r="1.25" fill="url(#gold)"/>
"""
const GOLD_CURLS := """
<path fill="url(#hair)" stroke-width="1.9" d="M49 39Q47 59 39 66L44 64Q38 73 29 73Q31 79 37 79Q31 86 24 84Q30 94 43 90L38 95Q59 94 61 74L70 48Z"/>
<path fill="none" stroke="@low" stroke-width="1.5" d="M35 76Q48 78 53 58M34 87Q47 87 53 72"/>
<path fill="@shine" stroke="none" d="M41 72L48 65L44 71L48 70L42 74L36 75ZM31 86L37 86L43 82L39 86Z"/>
"""
const BLADE := """
<path fill="#65a45b" stroke-width="1.25" d="M0 0Q8 -13 25 -11Q16 -1 0 0Z"/>
<path fill="none" stroke="#cdea8b" stroke-width="1.25" d="M0 0L18 -9"/>
"""
const PENNANT := """
<path fill="#13425a" stroke-width="1.9" d="M0 0H20V31L10 25L0 31Z"/>
<path fill="#258990" stroke="none" d="M1 1H6V25L1 28ZM14 1H19V28L14 23Z"/>
<path fill="none" stroke="#ffce6a" stroke-width="1.15" d="M2 2V27L10 22L18 27V2"/>
<circle cx="10" cy="12" r="6" fill="#0d455e" stroke="#ebc778" stroke-width="1.2"/>
<path fill="#ffedac" stroke="none" d="M10 2L12 10L19 12L12 14L10 22L8 14L1 12L8 10Z"/>
"""
