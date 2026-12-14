= Stabilizacja uczenia i konfiguracja końcowa

W poprzednim rozdziale opisano trzy serie uruchomień CNN (A, B i C), różniące się protokołem uczenia. W każdej z nich walidacyjne macro-F1 i strata walidacyjna zmieniały się bardzo silnie z epoki na epokę, mimo że strata treningowa malała płynnie. Ten rozdział opisuje przyczynę tej niestabilności, sposób jej usunięcia oraz konfigurację końcową (ang. _final setup_), w której wyniki ustabilizowały się. To właśnie ona jest najlepszą wersją modelu uzyskaną w pracy.

== Niestabilność walidacji w seriach A, B i C

We wszystkich seriach walidacyjne macro-F1 wahało się w zakresie 0,29–0,74, a strata walidacyjna miała skoki do około 1,6–1,8. Zmiana parametrów regularyzacyjnych (dropout 0,4 → 0,2, zanik wag 10⁻⁴ → 5·10⁻³) i obniżenie współczynnika uczenia nie wpłynęły istotnie na ten efekt. Analiza rozkładu przewidywanych klas na zbiorze walidacyjnym (297 nagrań, po 57–66 na klasę) pokazała, że w „złych” epokach jedna klasa pochłaniała nawet 180–220 predykcji, przy czym za każdym razem była to inna klasa. Wyklucza to trudny gatunek lub wadliwy podział danych jako przyczynę: błąd nie był związany z konkretną klasą, tylko pojawiał się losowo w różnych epokach.

Niski rozrzut wyników testowych w seriach B i C (@tab:serie) nie przeczy temu obrazowi. Model wybierany przez early stopping pochodził z epoki o najwyższym walidacyjnym macro-F1, a przy tak zaszumionej walidacji bywała to epoka „szczęśliwa”, a nie rzeczywiście najlepsza. W jednej z prób pośrednich (po zmianach regularyzacji) zgłaszane wyniki testowe wynosiły 0,707, 0,697 i 0,640 (średnio około 0,68) i były obarczone takim szumem selekcji.

== Diagnoza: statystyki BatchNorm

Postawiono hipotezę, że przyczyną są statystyki normalizacji wsadowej (BatchNorm) w trybie ewaluacji. Średnie kroczące (momentum 0,1) odzwierciedlają jedynie ostatnie kilkanaście partii treningowych i mogą nie nadążać za zmieniającymi się wagami, więc w trybie ewaluacji sieć normalizuje aktywacje innymi statystykami niż te, które odpowiadają bieżącym wagom.

Aby to zweryfikować, dla każdej epoki obliczono macro-F1 na kopii modelu, w której statystyki BatchNorm odbudowano od zera na około 1280 losowych oknach treningowych (średnia kumulatywna, bez zmiany wag). W epokach, w których surowe macro-F1 spadało do 0,29–0,41, wartość po rekalibracji pozostawała na poziomie 0,69–0,72, a po 20. epoce mieściła się stabilnie w przedziale około 0,67–0,73 dla wszystkich ziaren. Potwierdziło to, że wagi sieci były poprawne, a źródłem niestabilności były statystyki BatchNorm, a nie przeuczenie.

== Problem statystyk BatchNorm w literaturze

Niestabilność walidacji opisana na początku tego rozdziału jest znanym zjawiskiem. Warstwa BatchNorm @ioffe2015batchnorm w czasie treningu normalizuje aktywacje statystykami bieżącej partii, a w czasie ewaluacji – oszacowaniem statystyk całej populacji, zwykle średnią kroczącą (EMA). Ta różnica zachowania jest źródłem typowych błędów.

Wu i Johnson w przeglądzie _Rethinking "Batch" in BatchNorm_ @wu2021rethinking pokazują, że EMA może dawać niedokładne statystyki i przez to niestabilne wyniki walidacji. Jako rozwiązanie omawiają _PreciseBN_: statystyki wyznacza się ponownie dla ustalonych wag, na wielu partiach, i według ich eksperymentów wystarcza do tego 10³–10⁴ próbek. Opisana w następnym podrozdziale funkcja `recal_model` (40 partii po 32 okna, około 1280 próbek) realizuje tę samą ideę i mieści się w tym zakresie. Autorzy zwracają też uwagę na niezgodność statystyk przy zmianie domeny danych, co może mieć znaczenie dla naszego testu na GTZAN.

Inne prace dotyczące tego problemu:

- Batch Renormalization @ioffe2017renorm ogranicza rozbieżność między statystykami treningowymi i testowymi, zwłaszcza przy małych lub zależnych partiach.
- Group Normalization @wu2018groupnorm normalizuje w grupach kanałów i nie zależy od wielkości partii, więc usuwa różnicę między treningiem a testem.
- EvalNorm @singh2019evalnorm koryguje statystyki używane podczas ewaluacji bez ponownego treningu.
- AdaBN @li2016adabn zastępuje statystyki BatchNorm statystykami domeny docelowej. Można je sprawdzić dla GTZAN, zaznaczając, że model korzysta wtedy z nieetykietowanych danych testowych.
- W metodzie uśredniania wag SWA @izmailov2018swa statystyki BatchNorm również wyznacza się na nowo po zmianie wag.

Naturalnym eksperymentem kontrolnym byłoby porównanie, przy tych samych ziarnach i hiperparametrach, czterech wariantów: BatchNorm z EMA, z mniejszym momentum, z rekalibracją oraz GroupNorm. Pozwoliłoby to oddzielić wpływ normalizacji od pozostałych zmian wprowadzonych w konfiguracji końcowej.

== Rozwiązanie: rekalibracja BatchNorm

Rozwiązaniem jest funkcja `recal_model`, która (1) tworzy kopię modelu, (2) resetuje statystyki BatchNorm i ustawia `momentum = None` (średnia kumulatywna zamiast średniej kroczącej), (3) przełącza kopię w tryb treningowy i przepuszcza przez nią, bez gradientów i bez aktualizacji wag, 40 partii po 32 losowe okna treningowe (około 1280 okien), a następnie (4) zwraca model z odbudowanymi statystykami. Ten model jest używany do obliczania walidacyjnego macro-F1, wyboru najlepszej epoki, zapisu punktu kontrolnego oraz oceny końcowej na zbiorach testowych FMA i GTZAN. Dzięki temu early stopping wybiera epokę na podstawie metryki, która nie zależy od przypadkowego stanu statystyk BatchNorm.

== Konfiguracja końcowa

Poza rekalibracją BatchNorm dostrojono hiperparametry. Konfigurację końcową zestawiono w @tab:final-hiper. W stosunku do serii A–C zmieniono m.in. optymalizator (AdamW z zanikiem wag 5·10⁻³), współczynnik uczenia (3·10⁻⁴), długość harmonogramu cosine (96 epok) i cierpliwość early stopping (16 epok), a głowicę klasyfikującą zastąpiono małą siecią w pełni połączoną z trzema warstwami dropout. Wejściem jest okno 256 ramek mel-spektrogramu (około 11,9 s) o losowym położeniu w czasie treningu (augmentacja); przy walidacji i teście uśredniane są prawdopodobieństwa z trzech okien o początkach 0, 192 i 384. Sieć ma 250 901 parametrów uczonych (cztery bloki konwolucyjne jak wcześniej: 240 960 parametrów, głowica: 9 941).

#figure(
  table(
    columns: 2,
    align: (left, center),
    stroke: 0.5pt,
    inset: (x: 5pt, y: 4pt),
    table.header([*Hiperparametr*], [*Wartość*]),
    [Optymalizator], [AdamW],
    [Początkowy współczynnik uczenia], [3·10⁻⁴],
    [Zanik wag (weight decay)], [5·10⁻³],
    [Harmonogram uczenia], [cosine annealing, `T_max` = 96 epok],
    [Rozmiar paczki], [32],
    [Maks. liczba epok], [96],
    [Early stopping], [macro-F1 walidacyjne (po rekalibracji BatchNorm), cierpliwość 16 epok],
    [Głowica klasyfikująca], [128 → 64 → 24 → 5, ReLU między warstwami],
    [Dropout (przed kolejnymi warstwami liniowymi)], [0,3; 0,2; 0,1],
    [Okno wejściowe], [256 ramek; losowe przy treningu, 3 okna przy ocenie],
    [Rekalibracja BatchNorm], [40 partii × 32 okna, `momentum = None`],
    [Liczba parametrów], [250 901],
    [Ziarna losowości], [0, 1, 2],
  ),
  caption: [Hiperparametry konfiguracji końcowej CNN.],
) <tab:final-hiper>

== Przebieg uczenia

Po wprowadzeniu zmian wyniki ustabilizowały się. Po 20. epoce walidacyjne macro-F1 mieści się w wąskim przedziale (0,67–0,74 dla ziarna 0, 0,65–0,74 dla ziarna 1 i 0,65–0,72 dla ziarna 2; odchylenie standardowe około 0,02), a strata walidacyjna po 10. epoce nie przekracza 0,91, wobec skoków do 1,6–1,8 w poprzednich seriach. Krzywe walidacyjne rosną w przybliżeniu monotonicznie i wypłaszczają się (@fig:final-krzywe). Early stopping zatrzymał trening po 66, 91 i 53 epokach, wybierając epoki 50, 75 i 37 (ziarna 0, 1, 2); trening jednego ziarna trwał od 112 do 188 sekund. Różnica między dokładnością treningową a walidacyjną rośnie z czasem (w epoce wybranej: 0,77 wobec 0,75, 0,84 wobec 0,75 i 0,74 wobec 0,73), co wskazuje na umiarkowane przeuczanie, które wybór najlepszej epoki ogranicza.

#figure(
  image("grafika/final_krzywe_uczenia.png", width: 100%),
  caption: [Krzywe uczenia CNN w konfiguracji końcowej (średnia z trzech ziaren, obszar zacieniowany – rozrzut między ziarnami): strata, dokładność, walidacyjne macro-F1 i współczynnik uczenia. Pionowa linia oznacza epokę 50.],
) <fig:final-krzywe>

== Wyniki konfiguracji końcowej

#figure(
  table(
    columns: 5,
    align: (left, center, center, center, center),
    stroke: 0.5pt,
    inset: (x: 5pt, y: 4pt),
    table.header([*Model / ziarno*], [*macro-F1 (FMA)*], [*accuracy (FMA)*], [*macro-F1 (GTZAN)*], [*accuracy (GTZAN)*]),
    [Drzewo decyzyjne (ziarna 0, 1, 2)], [0,602], [0,599], [0,516], [0,527],
    [CNN, ziarno 0], [0,711], [0,716], [0,636], [0,663],
    [CNN, ziarno 1], [0,702], [0,709], [0,665], [0,687],
    [CNN, ziarno 2], [0,718], [0,727], [0,682], [0,699],
    [*CNN, średnia*], [*0,710*], [*0,717*], [*0,661*], [*0,683*],
    [CNN, odch. std. macro-F1], [0,006], [–], [0,019], [–],
  ),
  caption: [Wyniki konfiguracji końcowej na zbiorze testowym FMA i na zbiorze GTZAN. Odchylenie standardowe z trzech ziaren (z populacji); odchylenie z próby wynosi 0,008 (FMA) i 0,023 (GTZAN). Walidacyjne macro-F1 CNN: 0,735.],
) <tab:final-wyniki>

Średnie macro-F1 sieci CNN wynosi 0,710 na FMA i 0,661 na GTZAN, a wyniki poszczególnych ziaren są bardzo zbliżone (@tab:final-wyniki): odchylenie standardowe wynosi 0,006 na FMA i 0,019 na GTZAN. Każde z trzech uruchomień przewyższa drzewo decyzyjne (0,602 i 0,516) na obu zbiorach.

#figure(
  table(
    columns: 6,
    align: (left, center, center, center, center, center),
    stroke: 0.5pt,
    inset: (x: 5pt, y: 4pt),
    table.header([*Model / ziarno*], [*Classical*], [*Hip-Hop*], [*Jazz*], [*Pop*], [*Rock*]),
    table.cell(colspan: 6, align: left)[*FMA, zbiór testowy*],
    [Drzewo decyzyjne], [0,81], [0,72], [0,54], [0,32], [0,61],
    [CNN, ziarno 0], [0,81], [0,82], [0,69], [0,50], [0,74],
    [CNN, ziarno 1], [0,80], [0,86], [0,68], [0,44], [0,74],
    [CNN, ziarno 2], [0,80], [0,86], [0,69], [0,48], [0,75],
    [*CNN, średnia*], [*0,80*], [*0,85*], [*0,69*], [*0,47*], [*0,74*],
    table.cell(colspan: 6, align: left)[*GTZAN*],
    [Drzewo decyzyjne], [0,73], [0,61], [0,51], [0,31], [0,42],
    [CNN, ziarno 0], [0,95], [0,71], [0,88], [0,27], [0,38],
    [CNN, ziarno 1], [0,98], [0,71], [0,90], [0,33], [0,41],
    [CNN, ziarno 2], [0,93], [0,75], [0,84], [0,36], [0,54],
    [*CNN, średnia*], [*0,95*], [*0,72*], [*0,87*], [*0,32*], [*0,44*],
  ),
  caption: [F1 dla poszczególnych gatunków w konfiguracji końcowej.],
) <tab:final-f1>

Na FMA CNN poprawia względem drzewa wszystkie klasy z wyjątkiem Classical (0,80 wobec 0,81): największy zysk dotyczy klas Hip-Hop (0,85 wobec 0,72), Jazz (0,69 wobec 0,54) i Rock (0,74 wobec 0,61), a klasa Pop, wciąż najsłabsza, wzrosła z 0,32 do 0,47. Na GTZAN sieć bardzo dobrze rozpoznaje Classical i Jazz (0,95 i 0,87), natomiast klasy Pop (0,32) i Rock (0,44) są rozpoznawane słabo, na poziomie zbliżonym do drzewa (@tab:final-f1, @fig:final-f1).

#figure(
  image("grafika/final_f1_klasy.png", width: 100%),
  caption: [F1 dla poszczególnych gatunków: drzewo decyzyjne i CNN w konfiguracji końcowej.],
) <fig:final-f1>

Macierze pomyłek (@fig:final-cm) pokazują, że na FMA najczęstszą pomyłką CNN jest klasyfikowanie Pop jako Rock (13, 15 i 19 z 57 nagrań w ziarnach 0, 1, 2) i jako Hip-Hop (12, 11 i 8) oraz Classical jako Jazz (13, 11 i 7 z 53). Na GTZAN dominuje mylenie Pop z Hip-Hop (66, 60 i 52 ze 100 fragmentów; dla drzewa 58) oraz Rock z Pop (63, 62 i 48), więc tylko 25–39 fragmentów Rock jest rozpoznawanych poprawnie.

#figure(
  image("grafika/final_macierze_pomylek.png", width: 95%),
  caption: [Macierze pomyłek w konfiguracji końcowej: drzewo decyzyjne (u góry) i CNN (u dołu) na zbiorze testowym FMA (po lewej) i na zbiorze GTZAN (po prawej). Dla CNN w nawiasach podano średnią liczbę nagrań z trzech ziaren.],
) <fig:final-cm>

== Kryteria sukcesu i hipoteza badawcza

#figure(
  table(
    columns: 5,
    align: (left, center, center, center, center),
    stroke: 0.5pt,
    inset: (x: 5pt, y: 4pt),
    table.header([*Kryterium*], [*Próg DT*], [*Wynik DT*], [*Próg CNN*], [*Wynik CNN*]),
    [macro-F1, FMA], [≥ 0,45], [0,602 ✓], [≥ 0,60], [0,710 ✓ (każde ziarno ≥ 0,702)],
    [liczba klas z F1 ≥ 0,50, FMA], [≥ 2 z 5], [4 ✓], [≥ 3 z 5], [4, 4, 4 ✓],
    [najgorsza klasa, FMA], [≥ 0,20], [0,324 ✓], [≥ 0,30], [0,472 ✓ (ziarna: 0,495; 0,436; 0,484)],
    [macro-F1, GTZAN], [≥ 0,30], [0,516 ✓], [≥ 0,40], [0,661 ✓ (minimum 0,636)],
    [odch. std. macro-F1 (3 ziarna)], [≤ 0,03], [0,000 ✓], [≤ 0,03], [0,006 ✓],
  ),
  caption: [Zestawienie wyników konfiguracji końcowej z celami ilościowymi z @tab:cele.],
) <tab:final-kryteria>

Wszystkie kryteria z @tab:cele są spełnione zarówno przez drzewo, jak i przez CNN, także przy ocenie każdego ziarna z osobna (@tab:final-kryteria). W odróżnieniu od serii C spełnione jest również kryterium najgorszej klasy w każdym ziarnie.

#figure(
  table(
    columns: 4,
    align: (left, center, center, center),
    stroke: 0.5pt,
    inset: (x: 5pt, y: 4pt),
    table.header([*Zbiór / ziarno CNN*], [*macro-F1 CNN − DT*], [*95% przedział ufności*], [*Przedział zawiera 0?*]),
    table.cell(colspan: 4, align: left)[*FMA, zbiór testowy*],
    [ziarno 0], [+0,109], [\[0,050; 0,172\]], [nie],
    [ziarno 1], [+0,101], [\[0,043; 0,161\]], [nie],
    [ziarno 2], [+0,116], [\[0,052; 0,182\]], [nie],
    [średnia z trzech ziaren], [+0,109], [\[0,052; 0,168\]], [nie],
    table.cell(colspan: 4, align: left)[*GTZAN*],
    [ziarno 0], [+0,121], [\[0,074; 0,167\]], [nie],
    [ziarno 1], [+0,150], [\[0,105; 0,197\]], [nie],
    [ziarno 2], [+0,167], [\[0,121; 0,214\]], [nie],
    [średnia z trzech ziaren], [+0,146], [\[0,102; 0,189\]], [nie],
  ),
  caption: [Różnica macro-F1 między CNN w konfiguracji końcowej a drzewem decyzyjnym wraz z 95% przedziałem ufności (bootstrap, 2000 powtórzeń, próbkowanie przykładów testowych).],
) <tab:final-bootstrap>

Hipoteza badawcza jest dla konfiguracji końcowej potwierdzona w zakresie przyjętych kryteriów. Średnia przewaga CNN nad drzewem wynosi +0,109 macro-F1 na FMA (przedział \[0,052; 0,168\]) i +0,146 na GTZAN (przedział \[0,102; 0,189\]); przedziały nie zawierają zera także dla każdego ziarna z osobna (@tab:final-bootstrap), a odchylenie standardowe wyników (0,006 i 0,019) jest wielokrotnie mniejsze od różnicy i mieści się w limicie 0,03 (na FMA). W porównaniu z serią C przewaga na zbiorze głównym wzrosła z około 0,06 do około 0,11, tak że dolna granica przedziału leży wyraźnie powyżej zera. Dodatkowo obliczono głosowanie większościowe trzech sieci: daje ono macro-F1 0,728 na FMA (accuracy 0,734) i 0,664 na GTZAN (accuracy 0,689), czyli o 0,018 i 0,003 więcej niż średnia pojedynczych uruchomień. Przy zbiorze testowym liczącym 282 nagrania różnicy tej nie interpretujemy.

== Porównanie z seriami A, B i C

#figure(
  table(
    columns: 5,
    align: (left, center, center, center, center),
    stroke: 0.5pt,
    inset: (x: 5pt, y: 4pt),
    table.header([*Konfiguracja*], [*macro-F1 FMA*], [*macro-F1 GTZAN*], [*CNN − DT, FMA (95% PU)*], [*Odch. std. ≤ 0,03 (FMA)?*]),
    [A], [0,622 ± 0,055], [0,548 ± 0,061], [+0,021 \[−0,037; 0,077\]], [nie],
    [B], [0,690 ± 0,018], [0,676 ± 0,017], [+0,089 \[0,030; 0,146\]], [tak],
    [C], [0,663 ± 0,004], [0,737 ± 0,010], [+0,062 \[0,008; 0,120\]], [tak],
    [*Końcowa*], [*0,710 ± 0,006*], [*0,661 ± 0,019*], [*+0,109 \[0,052; 0,168\]*], [*tak*],
  ),
  caption: [Porównanie serii A, B i C z konfiguracją końcową CNN. Drzewo decyzyjne: macro-F1 0,602 (FMA) i 0,516 (GTZAN).],
) <tab:final-porownanie>

Konfiguracja końcowa daje najwyższe macro-F1 na zbiorze głównym (0,710) przy małym rozrzucie między ziarnami (0,006), a jej walidacyjne krzywe są stabilne, czego nie można powiedzieć o seriach A–C (@tab:final-porownanie). Na GTZAN wynik końcowy (0,661) jest natomiast niższy niż w serii C (0,737) i zbliżony do serii B (0,676), a jego rozrzut (0,019) jest większy niż w C (0,010). GTZAN traktujemy jako pomocniczy test transferu, a przyczyny tej różnicy nie sprawdzono.

Porównanie to ma ograniczenia. Rekalibrację BatchNorm i dostrojenie hiperparametrów wprowadzono łącznie (zmieniono też optymalizator, głowicę klasyfikującą, okna wejściowe i zanik wag), więc nie można oddzielić wkładu poszczególnych zmian w poprawie wyniku. Konfigurację dobierano iteracyjnie, a wyniki testowe poprzednich prób były znane, więc wynik testowy może być nieco optymistyczny; konfiguracja drzewa była wybierana wyłącznie na walidacji. Pozostają w mocy ograniczenia wymienione w podrozdziale „Wnioski z eksperymentów podstawowych”: mały zbiór testowy FMA (282 nagrania), tylko trzy ziarna bez zmiany podziału danych oraz znane wady zbioru GTZAN.
