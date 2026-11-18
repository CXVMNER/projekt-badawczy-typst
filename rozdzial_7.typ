= Opis wyników prac

#let cls = ("Classical", "Hip-Hop", "Jazz", "Pop", "Rock")

// Macierz pomyłek: wiersze – klasa rzeczywista, kolumny – klasa przewidziana.
#let cm(m) = table(
  columns: 6,
  align: center + horizon,
  stroke: 0.5pt,
  table.header([*Rzecz. / przew.*], ..cls.map(c => [*#c*])),
  ..m
    .enumerate()
    .map(((i, row)) => (
      [*#cls.at(i)*],
      ..row.enumerate().map(((j, v)) => if i == j { [*#v*] } else { [#v] }),
    ))
    .flatten(),
)

Rozdział przedstawia wyniki eksperymentów zaplanowanych w rozdziale 4 i opisanych w rozdziale 6. Oba modele – drzewo decyzyjne oparte na cechach akustycznych oraz sieć CNN analizująca mel-spektrogramy – wytrenowano i oceniono w jednolitym protokole: na podzbiorze FMA-medium z podziałem rozłącznym względem wykonawców oraz, bez dotrenowywania, na pięciu wspólnych gatunkach zbioru GTZAN. Każdy model uruchomiono trzykrotnie, z ziarnami losowości 0, 1 i 2. Wszystkie podane liczby pochodzą z zapisanych wyników i predykcji eksperymentów.

== Konfiguracja eksperymentów

Zbiór testowy FMA liczy 282 nagrania (Classical – 53, Hip-Hop – 57, Jazz – 57, Pop – 57, Rock – 58), zbiór walidacyjny 297 nagrań, a zbiór GTZAN użyty do testu transferu 499 fragmentów (po 100 w każdej klasie, z wyjątkiem klasy Jazz, w której jest ich 99). Przy pięciu klasach skuteczność klasyfikatora losowego wynosi 0,20, a za wynik minimalny uznano macro-F1 równe 0,40 (dwukrotność poziomu losowego).

Drzewo decyzyjne (`DecisionTreeClassifier`) trenowano z parametrami `max_depth = 8` i `min_samples_leaf = 20`. Sieć CNN trenowano optymalizatorem Adam (współczynnik uczenia 1e-3, rozmiar paczki 32) przez maksymalnie 40 epok, z early stopping na macro-F1 zbioru walidacyjnego (cierpliwość: 8 epok); do oceny użyto modelu z epoki o najwyższym walidacyjnym macro-F1. Jako miarę główną przyjęto macro-F1; raportowano ponadto dokładność (accuracy), F1 dla każdej klasy oraz macierze pomyłek.

Do oceny istotności różnic zastosowano sparowany bootstrap na przykładach testowych (2000 powtórzeń, 95% przedział percentylowy różnicy macro-F1 między CNN a drzewem). Bootstrap uwzględnia wyłącznie zmienność wynikającą ze skończonej liczby nagrań testowych; zmienność związaną z inicjalizacją i przebiegiem treningu opisuje odchylenie standardowe z trzech ziaren.

== Wyniki klasyfikacji

#figure(
  table(
    columns: (auto, auto, auto, auto, auto),
    align: (left, center, center, center, center),
    stroke: 0.5pt,
    table.header([*Model / ziarno*], [*macro-F1 (FMA)*], [*accuracy (FMA)*], [*macro-F1 (GTZAN)*], [*accuracy (GTZAN)*]),
    [Drzewo decyzyjne (ziarna 0, 1, 2)], [0,602], [0,599], [0,516], [0,527],
    [CNN, ziarno 0], [0,578], [0,606], [0,590], [0,613],
    [CNN, ziarno 1], [0,581], [0,606], [0,502], [0,541],
    [CNN, ziarno 2], [0,693], [0,706], [0,681], [0,705],
    [*CNN, średnia*], [*0,617*], [*0,640*], [*0,591*], [*0,620*],
    [CNN, odch. std. macro-F1], [0,054], [–], [0,073], [–],
  ),
  caption: [Wyniki obu modeli na zbiorze testowym FMA oraz na zbiorze GTZAN. Odchylenie standardowe policzono z trzech ziaren jako odchylenie z populacji; odchylenie z próby wynosi odpowiednio 0,066 (FMA) i 0,090 (GTZAN).],
) <tab:wyniki-glowne>

Drzewo decyzyjne uzyskało macro-F1 równe 0,602 na FMA i 0,516 na GTZAN. Wynik jest identyczny dla wszystkich trzech ziaren: przy ustalonym podziale danych i ustalonych hiperparametrach uczenie drzewa jest deterministyczne. Średnie macro-F1 sieci CNN wyniosło 0,617 na FMA i 0,591 na GTZAN, jednak poszczególne uruchomienia różnią się znacznie (@tab:wyniki-glowne). Ziarna 0 i 1 dały na FMA wyniki nieco gorsze od drzewa (0,578 i 0,581), a ziarno 2 – wyraźnie lepszy (0,693). Na walidacji kolejność jest taka sama (drzewo: 0,612; CNN: 0,633, 0,591 i 0,737). Za wybrany model uznano epokę 3 dla ziarna 0, epokę 1 dla ziarna 1 i epokę 29 dla ziarna 2. Ze względu na cierpliwość równą 8 trening zakończył się odpowiednio po epokach 11, 9 i 37. W ziarnach 0 i 1 funkcja straty treningowej wciąż malała w chwili zatrzymania (około 0,86 i 0,88), podczas gdy w ziarnie 2 spadła do około 0,58. Walidacyjne macro-F1 zmienia się przy tym bardzo silnie z epoki na epokę (w ziarnie 0 od 0,25 do 0,63, w ziarnie 2 od 0,36 do 0,74).

=== F1 dla poszczególnych klas

#figure(
  table(
    columns: (auto, auto, auto, auto, auto, auto),
    align: (left, center, center, center, center, center),
    stroke: 0.5pt,
    table.header([*Model / ziarno*], ..cls.map(c => [*#c*])),
    table.cell(colspan: 6, align: left)[*FMA, zbiór testowy*],
    [Drzewo decyzyjne], [0,81], [0,72], [0,54], [0,32], [0,61],
    [CNN, ziarno 0], [0,72], [0,75], [0,42], [0,32], [0,68],
    [CNN, ziarno 1], [0,75], [0,73], [0,41], [0,37], [0,65],
    [CNN, ziarno 2], [0,80], [0,85], [0,67], [0,40], [0,74],
    [CNN, średnia], [0,76], [0,78], [0,50], [0,36], [0,69],
    table.cell(colspan: 6, align: left)[*GTZAN*],
    [Drzewo decyzyjne], [0,73], [0,61], [0,51], [0,31], [0,42],
    [CNN, ziarno 0], [0,81], [0,71], [0,53], [0,30], [0,60],
    [CNN, ziarno 1], [0,77], [0,68], [0,26], [0,24], [0,56],
    [CNN, ziarno 2], [0,95], [0,75], [0,77], [0,42], [0,51],
    [CNN, średnia], [0,84], [0,72], [0,52], [0,32], [0,55],
  ),
  caption: [F1 dla poszczególnych gatunków.],
) <tab:f1-klasy>

Zarówno dla drzewa, jak i dla CNN najlepiej rozpoznawane są klasy Classical i Hip-Hop, a najsłabiej – Pop (F1 w zakresie 0,32–0,40 na FMA i 0,24–0,42 na GTZAN). Klasa Jazz jest rozpoznawana na granicy progu 0,50: drzewo osiąga 0,54, a CNN – od 0,41 do 0,67 w zależności od ziarna.

=== Macierze pomyłek

#figure(
  grid(
    columns: 1,
    row-gutter: 1.2em,
    [*Drzewo decyzyjne* #cm(((40, 0, 10, 3, 0), (0, 43, 2, 8, 4), (3, 5, 30, 12, 7), (2, 11, 9, 18, 17), (1, 3, 3, 13, 38)))],
    [*CNN, ziarno 0* #cm(((51, 0, 2, 0, 0), (2, 38, 2, 8, 7), (26, 1, 20, 1, 9), (7, 4, 11, 13, 22), (2, 1, 4, 2, 49)))],
    [*CNN, ziarno 2* #cm(((38, 0, 15, 0, 0), (1, 49, 0, 5, 2), (3, 0, 46, 2, 6), (0, 8, 15, 17, 17), (0, 1, 4, 4, 49)))],
  ),
  caption: [Macierze pomyłek na zbiorze testowym FMA.],
) <tab:macierze>

Najczęstsze pomyłki drzewa to mylenie Pop z Rock (17 z 57 nagrań) i z Hip-Hop (11) oraz Jazz z Pop (12). Sieć CNN w ziarnach 0 i 1 często klasyfikuje Jazz jako Classical (26 z 57 nagrań w ziarnie 0 i 22 w ziarnie 1), a Pop jako Rock (22 w obu ziarnach); w ziarnie 2 pojawia się natomiast odwrotny błąd, czyli Classical klasyfikowane jako Jazz (15 z 53). Na zbiorze GTZAN około połowa fragmentów Pop jest przypisywana klasie Hip-Hop (58 ze 100 dla drzewa i 50, 50 oraz 47 dla CNN w kolejnych ziarnach).

== Weryfikacja kryteriów sukcesu

#figure(
  table(
    columns: (2.2fr, 1fr, 1fr, 1fr, 1.5fr),
    align: (left, center, center, center, center),
    stroke: 0.5pt,
    table.header([*Kryterium*], [*Próg DT*], [*Wynik DT*], [*Próg CNN*], [*Wynik CNN*]),
    [macro-F1, FMA], [≥ 0,45], [0,602 ✓], [≥ 0,60], [0,617 ✓ (średnia; ziarna 0 i 1 poniżej progu)],
    [liczba klas z F1 ≥ 0,50, FMA], [≥ 2 z 5], [4 ✓], [≥ 3 z 5], [3, 3, 4 ✓],
    [najgorsza klasa, FMA], [≥ 0,20], [0,32 ✓], [≥ 0,30], [0,32; 0,37; 0,40 ✓],
    [macro-F1, GTZAN], [≥ 0,30], [0,516 ✓], [≥ 0,40], [0,591 ✓ (minimum 0,502)],
    [odch. std. macro-F1 (3 ziarna)], [≤ 0,03], [0,000 ✓], [≤ 0,03], [0,054 ✗],
  ),
  caption: [Zestawienie wyników z celami ilościowymi z Tabela 4.1.],
) <tab:kryteria>

Oba modele przekroczyły próg nieudanego eksperymentu (macro-F1 ≥ 0,40) zarówno na FMA, jak i na GTZAN, a wszystkie kryteria dotyczące skuteczności z Tabela 4.1 zostały spełnione. Jedynym niespełnionym kryterium jest powtarzalność wyników sieci CNN: odchylenie standardowe macro-F1 wyniosło 0,054 (0,066 przy estymatorze z próby), czyli prawie dwukrotnie więcej niż dopuszczalne 0,03. Zerowe odchylenie drzewa wynika z jego deterministyczności i nie świadczy o odporności na zmianę podziału danych, ponieważ podział był we wszystkich uruchomieniach ten sam.

== Weryfikacja hipotezy badawczej

#figure(
  table(
    columns: (auto, auto, auto, auto),
    align: (left, center, center, center),
    stroke: 0.5pt,
    table.header([*Zbiór / ziarno CNN*], [*macro-F1 CNN − DT*], [*95% przedział ufności*], [*Przedział zawiera 0?*]),
    table.cell(colspan: 4, align: left)[*FMA, zbiór testowy*],
    [ziarno 0], [−0,024], [\[−0,085; 0,041\]], [tak],
    [ziarno 1], [−0,021], [\[−0,087; 0,046\]], [tak],
    [ziarno 2], [+0,092], [\[0,033; 0,155\]], [nie],
    [średnia z trzech ziaren], [+0,016], [\[−0,037; 0,070\]], [tak],
    table.cell(colspan: 4, align: left)[*GTZAN*],
    [ziarno 0], [+0,074], [\[0,024; 0,126\]], [nie],
    [ziarno 1], [−0,014], [\[−0,066; 0,036\]], [tak],
    [ziarno 2], [+0,165], [\[0,118; 0,213\]], [nie],
    [średnia z trzech ziaren], [+0,075], [\[0,032; 0,119\]], [nie],
  ),
  caption: [Różnica macro-F1 między siecią CNN a drzewem decyzyjnym wraz z 95% przedziałem ufności wyznaczonym metodą bootstrap (2000 powtórzeń, próbkowanie przykładów testowych).],
) <tab:bootstrap>

Hipoteza zakładała, że CNN osiągnie wyższe macro-F1 niż drzewo decyzyjne zarówno na FMA, jak i na GTZAN, przy odchyleniu standardowym nieprzekraczającym 0,03. Zgodnie z kryterium przyjętym w podrozdziale 4.5 o przewadze jednej metody można wnioskować tylko wtedy, gdy różnica przekracza zmienność między uruchomieniami i leży poza 95% przedziałem ufności. Wyniki oceniamy następująco:

- *FMA.* Średnia różnica na korzyść CNN wynosi 0,016, a jej przedział ufności ([−0,037; 0,070]) zawiera zero. Różnica jest znacznie mniejsza od odchylenia standardowego CNN (0,054). Nie ma więc podstaw do stwierdzenia, że CNN jest lepsza od drzewa na zbiorze głównym. Przewaga jest istotna wyłącznie w ziarnie 2.
- *GTZAN.* Średnia różnica (0,075) jest istotna według bootstrapu, jednak jest zbliżona do odchylenia standardowego CNN (0,073), a w ziarnie 1 CNN osiąga wynik niższy od drzewa (0,502 wobec 0,516). Kierunek różnicy jest więc zgodny z hipotezą, lecz jej wielkość zależy od ziarna.
- *Powtarzalność.* Warunek odchylenia standardowego ≤ 0,03 nie został spełniony przez CNN.

Hipoteza badawcza nie została zatem potwierdzona w pełnym brzmieniu: powtarzalność CNN jest niewystarczająca, a przewaga nad drzewem jest niewykazana na FMA i wykazana tylko jako średnia tendencja na GTZAN. Jednocześnie wyniki nie obalają możliwości, że przy lepiej ustabilizowanym treningu CNN, o czym świadczy ziarno 2, przewaga byłaby wyraźna.

== Odpowiedzi na pytania badawcze

*1. Czy CNN osiąga istotnie wyższe macro-F1 niż drzewo?* Nie na zbiorze głównym: różnica średnia 0,016 nie jest istotna statystycznie. Na GTZAN średnia przewaga wynosi 0,075 i jest istotna, ale zależna od ziarna (por. @tab:bootstrap).

*2. Które cechy mają największy wpływ na decyzje drzewa?* Według permutation importance (średnia z trzech ziaren) najważniejsze są: `rms_mean` (0,125, statystyka energii sygnału), `centroid_std` (0,071, zmienność centroidu widmowego), `dmfcc_std4` (0,046, zmienność delt MFCC) oraz kontrast widmowy (`contrast_mean5`: 0,033, `contrast_mean2`: 0,030, `contrast_mean4`: 0,027), `mfcc_std10` (0,031) i `dmfcc_std5` (0,030). Dominują zatem cechy opisujące energię i dynamikę sygnału, a nie średnie wartości MFCC. Cecha `rms_mean` ma wpływ ponad półtora raza większy niż druga w rankingu. Rozkład ważności jest bardzo podobny w trzech ziarnach (kolejność pierwszych trzech cech jest identyczna). Powiązanie ważności cech z konkretnymi błędami modelu nie zostało w tym etapie zbadane.

*3. W jakim stopniu modele generalizują się na GTZAN?* Obie metody tracą na jakości względem FMA: drzewo o 0,086 macro-F1 (z 0,602 do 0,516), a CNN średnio o 0,026 (z 0,617 do 0,591). Spadek jest więc mniejszy dla CNN, ale rozrzut między ziarnami (0,502–0,681) jest duży. Największy spadek F1 dotyczy klasy Rock (drzewo: z 0,61 do 0,42; CNN średnio: z 0,69 do 0,55) oraz Hip-Hop (drzewo: z 0,72 do 0,61; CNN średnio: z 0,78 do 0,72), a klasa Pop pozostaje najsłabsza na obu zbiorach (por. @tab:f1-klasy).

*4. Jaki jest wpływ podziału rozłącznego względem wykonawców?* Porównanie z podziałem losowym nie zostało w przedstawionych eksperymentach przeprowadzone, więc na to pytanie nie można jeszcze odpowiedzieć.

== Wnioski i ograniczenia

Drzewo decyzyjne okazało się mocnym punktem odniesienia: macro-F1 równe 0,602 jest o 0,15 wyższe od założonego progu 0,45 i praktycznie równe średniemu wynikowi CNN. Jego zaletami są deterministyczność, niski koszt obliczeniowy oraz możliwość interpretacji. Sieć CNN osiąga w najlepszym uruchomieniu wyraźnie wyższą jakość (macro-F1 0,693 na FMA i 0,681 na GTZAN), ale wyniki są niestabilne, a średnia przewaga nad drzewem na zbiorze głównym nie jest istotna.

Niestabilność CNN wynika w dużej mierze z przebiegu treningu. Walidacyjne macro-F1 jest bardzo zaszumione (zbiór walidacyjny liczy 297 nagrań), a early stopping z cierpliwością 8 epok reaguje na to szumem: w ziarnach 0 i 1 trening przerwano po 11 i 9 epokach, gdy strata treningowa jeszcze wyraźnie malała, a wybrano modele z epok 3 i 1, czyli niedotrenowane. Tylko w ziarnie 2 pojawił się dobry wynik walidacyjny dopiero w późniejszej fazie (epoka 29), co dało najlepszy model. Jest to wyjaśnienie oparte na logach treningu; nie sprawdzono go osobnym eksperymentem, więc nie można wykluczyć udziału innych czynników (inicjalizacja, niewielka liczba nagrań treningowych po podziale rozłącznym względem wykonawców). Naturalnymi kierunkami dalszych prac są zwiększenie cierpliwości lub minimalna liczba epok, wygładzanie kryterium (np. średnia krocząca z walidacyjnego macro-F1), zwiększenie liczby ziaren, augmentacja danych oraz zastosowanie wstępnie wytrenowanych reprezentacji, o których mowa w podrozdziale 3.3.

Przy interpretacji wyników należy uwzględnić następujące ograniczenia:

- zbiór testowy FMA jest niewielki (282 nagrania, 53–58 na klasę), więc przedziały ufności są szerokie (dla macro-F1 pojedynczego modelu około ±0,05);
- liczba ziaren wynosi tylko trzy, wobec czego oszacowanie odchylenia standardowego CNN jest niepewne, a ziarna nie zmieniały podziału danych;
- etykiety FMA pochodzą z metadanych serwisu, a zbiór GTZAN ma znane wady (powtórzenia, błędne etykiety, obecność tych samych wykonawców w jednej klasie [4]), dlatego wyniki na GTZAN traktujemy jako pomocniczy test transferu;
- bootstrap odzwierciedla zmienność wynikającą z doboru próbek testowych, a nie z procesu uczenia;
