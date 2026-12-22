= Fuzja CNN z modelem MERT

W rozdziale 9 sieć CNN osiągnęła na 16 klasach FMA macro-F1 0,424. Porównanie z CT-GateNet @ma2026ctgatenet sugerowało, że koder typu transformer może ten wynik podnieść. W tym rozdziale sprawdzono to bezpośrednio: do gałęzi CNN dołączono zamrożony model MERT @li2023mert i mały transformer uczony na jego reprezentacjach. Pytanie nie brzmi tylko, czy hybryda jest lepsza od samej CNN, ale czy gałąź CNN w ogóle uczestniczy w decyzji, gdy obok dostępny jest MERT.

== Konfiguracja

Protokół danych jest ten sam co w rozdziale 9: co najwyżej 300 nagrań na gatunek, 2697 treningowych, 575 walidacyjnych i 573 testowe, podział 70/15/15 rozłączny względem wykonawców, wagi klas `sqrt`, ziarna 0–9 bez zmiany podziału. Optymalizator, współczynnik uczenia i harmonogram też odpowiadają konfiguracji z @tab:final-hiper: AdamW, lr = 3·10⁻⁴, zanik wag 5·10⁻³, cosine annealing, do 96 epok, early stopping z cierpliwością 16.

Model ma dwie gałęzie.

*Gałąź CNN.* Wejściem jest mel-spektrogram normalizowany stałymi wyznaczonymi w rozdziale 9: μ = −45,458 dB oraz σ = 16,976 dB. Cztery bloki konwolucyjne mają liczby kanałów 1 → 32 → 64 → 128 → 128.

*Gałąź MERT.* Enkoder `m-a-p/MERT-v1-95M` @li2023mert ma około 95 mln parametrów i został wcześniej wytrenowany samonadzorująco. W tym eksperymencie nie jest dotrenowywany: zapisana liczba parametrów uczonych wynosi 2 110 543, więc nie obejmuje wag MERT. Z modelu pobierane są reprezentacje 13 warstw o wymiarze 768, przy częstotliwości próbkowania 24 kHz. Osadzenia agreguje się w oknach jednej sekundy do sekwencji 30 tokenów. Tę sekwencję koduje uczona sieć transformer o wymiarze 256, 4 głowach uwagi, 2 warstwach i dropout 0,1.

Obie gałęzie łączy głowica klasyfikująca (warstwa ukryta 128 neuronów, dropout 0,45) z 16 wyjściami. Fuzja jest wagą gałęzi CNN: albo uczoną bramką, albo wartością wymuszoną. Pozostała część wagi przypada gałęzi MERT.

== Trzy warianty

Każdy wariant uruchomiono na ziarnach 0–9. Porównanie (`compare.py`) podaje macro-F1, dokładność, F1 klas oraz 95% przedział sparowanego bootstrapu różnicy macro-F1 po utworach testowych.

- `hybrid` – obie gałęzie i uczona bramka (`fusion: gate`). Waga CNN jest zapisywana co epokę (`gate_cnn_w`) oraz na zbiorze testowym (`gate_cnn_weight_test`). W pliku konfiguracji jest też pole `fixed_w: 0,6`, ale przy fuzji bramkowej nie ono decyduje o wyniku.
- `hyb_mert` – sama gałąź MERT, bez CNN. To punkt odniesienia dla pytania, czy CNN cokolwiek wnosi.
- `hyb_fixed` – obie gałęzie, z udziałem wymuszonym po połowie. Bramka nie może wyłączyć CNN. Wariant sprawdza, czy słaby udział CNN w `hybrid` wynika tylko z odcięcia jej gradientu, czy CNN nie pomaga nawet wtedy, gdy musi uczestniczyć w predykcji.

== Uczona bramka pomija CNN

W przebiegu `hybrid` waga CNN spada w pierwszych epokach i zostaje niska do końca treningu (@fig:hyb-bramka, @tab:hyb-bramka). W epoce 1 wynosi średnio 0,279 (od 0,065 w ziarnie 8 do 0,519 w ziarnie 5). W epoce wybranej przez early stopping mieści się w zakresie 0,005–0,067, średnio 0,030. Na zbiorze testowym średnia wynosi 0,028, a zakres 0,004–0,060: w żadnym ziarnie udział CNN nie przekracza 0,07. Przy wagach sumujących się do jedności gałąź MERT dostaje około 97% fuzji. CNN jest więc w tym modelu praktycznie ignorowana, i to w każdym ziarnie, a nie w pojedynczym uruchomieniu.

Nie widać przy tym korzyści z większej wagi CNN. Najwyższe macro-F1 (ziarno 3: 0,503) ma najniższą wagę testową (0,004), a najniższe (ziarno 4: 0,429) wagę 0,051.

Trening kończy się wcześnie. Wybrana epoka to 6–27, a cały przebieg trwa 22–43 epoki (205–416 s na ziarnie). Walidacyjne macro-F1 w wybranej epoce wynosi 0,459–0,483. Reprezentacja MERT separuje klasy od początku, a bramka szybko przestaje używać CNN.

#[
#show table.cell: set text(size: 8.5pt)
#show table.cell: set par(justify: false)
#figure(
  table(
    columns: 6,
    align: (center, center, center, center, center, center),
    stroke: 0.5pt,
    inset: (x: 4pt, y: 3.5pt),
    table.header([*Ziarno*], [*Epoka wybr.*], [*Waga, ep. 1*], [*Waga, ep. wybr.*], [*Waga, test*], [*macro-F1 FMA*]),
    [0], [9], [0,337], [0,059], [0,052], [0,480],
    [1], [11], [0,178], [0,005], [0,005], [0,478],
    [2], [9], [0,244], [0,029], [0,032], [0,469],
    [3], [16], [0,277], [0,005], [0,004], [0,503],
    [4], [6], [0,299], [0,055], [0,051], [0,429],
    [5], [27], [0,519], [0,067], [0,060], [0,473],
    [6], [25], [0,315], [0,007], [0,008], [0,475],
    [7], [18], [0,210], [0,013], [0,011], [0,498],
    [8], [14], [0,065], [0,007], [0,008], [0,476],
    [9], [9], [0,346], [0,055], [0,052], [0,453],
    [*średnia*], [–], [*0,279*], [*0,030*], [*0,028*], [*0,473*],
  ),
  caption: [Przebieg `hybrid`: waga gałęzi CNN na początku treningu, w epoce wybranej przez early stopping i na zbiorze testowym oraz testowe macro-F1. Średnia z 10 ziaren.],
) <tab:hyb-bramka>
]

#figure(
  image("grafika/hyb_waga_cnn.png", width: 100%),
  caption: [Waga gałęzi CNN w przebiegu `hybrid`. Po lewej: przebieg w czasie treningu (szare linie – ziarna, czarna – średnia z epok, do których doszło co najmniej 5 ziaren). Linia przerywana oznacza udział 50% wymuszony w `hyb_fixed`, a nie wynik tego przebiegu. Po prawej: waga na zbiorze testowym.],
) <fig:hyb-bramka>

== Porównanie trzech wariantów

#[
#show table.cell: set text(size: 8.5pt)
#show table.cell: set par(justify: false)
#figure(
  table(
    columns: 6,
    align: (left, center, center, center, center, center),
    stroke: 0.5pt,
    inset: (x: 4pt, y: 3.5pt),
    table.header([*Wariant*], [*macro-F1 FMA*], [*accuracy FMA*], [*klas z F1 ≥ 0,50*], [*macro-F1 GTZAN*], [*odch. ≤ 0,03?*]),
    [CNN (rozdz. 9)], [0,424 ± 0,017], [0,495], [6/16], [0,189], [tak],
    [`hybrid`], [0,473 ± 0,020], [0,541], [9/16], [0,231 ± 0,011], [tak],
    [`hyb_mert`], [0,474 ± 0,015], [0,534], [8/16], [0,227 ± 0,020], [tak],
    [`hyb_fixed`], [0,477 ± 0,014], [0,542], [9/16], [0,243 ± 0,016], [tak],
  ),
  caption: [Wyniki 10 ziaren. Odchylenie standardowe macro-F1 jak w wyjściu `compare.py`. Dla CNN podano wartości z rozdziału 9; macro-F1 na GTZAN jest średnią po 16 klasach (9 nieobecnych w GTZAN dostaje F1 = 0), czyli tą samą wielkością, którą zwraca skrypt, a nie średnią po 7 klasach wspólnych.],
) <tab:hyb-wyniki>
]

Wobec CNN z rozdziału 9 każdy z trzech wariantów jest lepszy o około 0,05 macro-F1 na FMA (0,424 → 0,473–0,477) i o około 0,05 dokładności (0,495 → 0,534–0,542). Różnice między samymi wariantami są natomiast rzędu tysięcznych.

`hybrid` i `hyb_mert` mają macro-F1 0,473 i 0,474. Różnica `hybrid` − `hyb_mert` wynosi −0,001, a 95% przedział bootstrap po utworach \[−0,010; 0,009\] obejmuje zero (@tab:hyb-bootstrap). Hybryda z uczoną bramką jest więc nieodróżnialna od modelu bez CNN. Zgadza się to z wagą bramki około 0,03: skoro CNN i tak nie wchodzi do decyzji, jej obecność nie zmienia macro-F1.

Wymuszenie udziału 50/50 podnosi macro-F1 tylko do 0,477. Różnica `hyb_fixed` − `hyb_mert` wynosi +0,003, a przedział \[−0,007; 0,014\] też obejmuje zero. Nie da się stwierdzić, że dołożenie CNN poprawia macro-F1 na FMA nawet wtedy, gdy nie wolno jej pominąć. Oszacowania punktowe dokładności (0,542 wobec 0,534) i macro-F1 na GTZAN (0,243 wobec 0,227) są nieco wyższe, ale dla tych różnic nie liczono przedziału bootstrap, a odchylenia standardowe wynoszą 0,014–0,020. Nie traktujemy ich jako wykazanej przewagi.

Wszystkie trzy warianty spełniają warunek powtarzalności przyjęty wcześniej (odchylenie standardowe macro-F1 na FMA ≤ 0,03).

Liczba klas z F1 ≥ 0,50 wynosi 9/16 dla `hybrid` i `hyb_fixed` oraz 8/16 dla `hyb_mert`. Różnicę robi wyłącznie International (0,541 i 0,514 wobec 0,481). Przy nieistotnej różnicy macro-F1 nie jest to osobny wynik. Najgorszą klasą we wszystkich trzech wariantach pozostaje Easy Listening (F1 = 0; w teście są 2 nagrania).

#figure(
  table(
    columns: 4,
    align: (left, center, center, center),
    stroke: 0.5pt,
    inset: (x: 5pt, y: 4pt),
    table.header([*Porównanie*], [*Różnica macro-F1*], [*95% przedział*], [*Przedział zawiera 0?*]),
    [`hybrid` − `hyb_mert`], [−0,001], [\[−0,010; 0,009\]], [tak],
    [`hyb_fixed` − `hyb_mert`], [+0,003], [\[−0,007; 0,014\]], [tak],
  ),
  caption: [Różnica macro-F1 na zbiorze testowym FMA. Przedział to 95% przedział percentylowy sparowanego bootstrapu po utworach, tak jak w poprzednich rozdziałach.],
) <tab:hyb-bootstrap>

#[
#show table.cell: set text(size: 8pt)
#show table.cell: set par(justify: false)
#figure(
  table(
    columns: 5,
    align: (left, center, center, center, center),
    stroke: 0.5pt,
    inset: (x: 3.5pt, y: 3pt),
    table.header([*Klasa*], [*CNN*], [`hybrid`], [`hyb_mert`], [`hyb_fixed`]),
    [Classical], [0,637], [0,664], [0,670], [0,685],
    [Hip-Hop], [0,770], [0,749], [0,752], [0,753],
    [Jazz], [0,262], [0,643], [0,657], [0,661],
    [Pop], [0,073], [0,220], [0,197], [0,210],
    [Rock], [0,568], [0,643], [0,613], [0,610],
    [Electronic], [0,552], [0,567], [0,554], [0,572],
    [Experimental], [0,410], [0,419], [0,402], [0,412],
    [Folk], [0,481], [0,537], [0,545], [0,528],
    [Instrumental], [0,244], [0,286], [0,278], [0,261],
    [International], [0,388], [0,541], [0,481], [0,514],
    [Old-Time / Historic], [0,979], [0,955], [0,964], [0,973],
    [Country], [0,326], [0,416], [0,398], [0,424],
    [Soul-RnB], [0,369], [0,303], [0,343], [0,378],
    [Spoken], [0,684], [0,587], [0,624], [0,626],
    [Blues], [0,033], [0,044], [0,109], [0,024],
    [Easy Listening], [0,000], [0,000], [0,000], [0,000],
  ),
  caption: [F1 na zbiorze testowym FMA, średnia z 10 ziaren. Kolumna CNN pochodzi z @tab:k16-klasy; pozostałe z `compare.py`.],
) <tab:hyb-klasy>
]

Największy zysk MERT względem samej CNN dotyczy Jazzu (0,262 → około 0,65) i Popu (0,073 → około 0,20). Pop zostaje klasą słabą, a Blues i Easy Listening są nadal praktycznie nierozpoznawane. Spoken wypada u wariantów z MERT gorzej niż u CNN (0,684 wobec 0,587–0,626); Soul-RnB jest zbliżony (0,369 wobec 0,303–0,378). Między `hybrid`, `hyb_mert` i `hyb_fixed` różnice klasowe są małe. Wyjątkiem, który trzeba traktować ostrożnie (11 nagrań testowych), jest Blues: F1 wynosi 0,109 dla samej gałęzi MERT, 0,044 po uczonej bramce i 0,024 przy wymuszonym 50/50. Dołożenie CNN tej klasy nie poprawia.

== Wnioski

Na tym zbiorze i w tej architekturze fuzja CNN z MERT nie daje modelu lepszego niż sam MERT. Uczona bramka sprowadza wagę CNN do około 0,03 we wszystkich dziesięciu ziarnach, a macro-F1 hybrydy pokrywa się z macro-F1 gałęzi MERT (różnica −0,001, przedział obejmuje zero). Kontrola z wagą wymuszoną 50/50 pokazuje, że nie jest to wyłącznie efekt odcięcia gradientu: nawet gdy CNN musi uczestniczyć w predykcji, przyrost macro-F1 na FMA (+0,003) nie jest istotny.

Lepsza od CNN z rozdziału 9 jest więc reprezentacja MERT (około +0,05 macro-F1), a nie połączenie obu gałęzi. Dla raportu jest to wynik negatywny, ale ważny: dokładanie CNN do zamrożonego MERT nie jest tu uzasadnione uzyskanym macro-F1.

Ograniczenia. Sprawdzono jedną postać fuzji – wspólną dla wszystkich utworów wagę, albo uczoną, albo ustawioną na 0,5 – a nie konkatenację cech ani bramkę zależną od nagrania. Nie strojono innych stosunków niż 50/50. Uczona bramka i tak zbiegła do wagi bliskiej zera, więc szukanie optimum w okolicy połowy nie rokuje wyraźnie wyższego macro-F1. MERT pozostaje zamrożony, podział danych jest jeden dla wszystkich ziaren, a Easy Listening i Blues mają za mało nagrań testowych, by oceniać je osobno. Przedział bootstrap nie uwzględnia grupowania utworów według wykonawców, tak jak w poprzednich rozdziałach.
