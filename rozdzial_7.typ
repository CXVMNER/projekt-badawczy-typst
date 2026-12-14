= Opis wyników prac

// Ustaw na true po uruchomieniu gen_spektrogramy.py (tworzy grafika/spektrogramy_przyklady.png).
#let mam-spektrogramy = false

Rozdział przedstawia konfigurację i wyniki eksperymentów zaplanowanych w rozdziale 4 i opisanych w rozdziale 6. Porównano dwa odmienne podejścia: *klasyczne*, w którym drzewo decyzyjne (DT) klasyfikuje wektor ręcznie wyznaczonych cech akustycznych, oraz *głębokie*, w którym konwolucyjna sieć neuronowa (CNN) analizuje mel-spektrogram. Oba modele wytrenowano i oceniono w jednolitym protokole: na podzbiorze FMA-medium z podziałem rozłącznym względem wykonawców oraz, bez dotrenowywania, na pięciu wspólnych gatunkach zbioru GTZAN. Każdy model uruchomiono trzykrotnie, z ziarnami losowości 0, 1 i 2. Wszystkie podane liczby pochodzą z zapisanych wyników i predykcji eksperymentów.

== Konfiguracja eksperymentów

=== Zbiory danych i podział

Eksperymenty wykorzystują 5 gatunków (Classical, Hip-Hop, Jazz, Pop, Rock) z FMA-medium oraz te same gatunki ze zbioru GTZAN. Podział FMA na zbiory treningowy, walidacyjny i testowy (70/15/15) jest *rozłączny względem wykonawców*: żaden wykonawca nie występuje w więcej niż jednym zbiorze (liczba wykonawców: 570 w zbiorze treningowym, 129 w walidacyjnym i 106 w testowym). Liczności zestawiono w @tab:podzial. Zbiór GTZAN służy wyłącznie do testu transferu: modele nie widzą go podczas uczenia ani wyboru hiperparametrów. Przy pięciu klasach skuteczność klasyfikatora losowego wynosi 0,20, a za wynik minimalny przyjęto macro-F1 równe 0,40.

#figure(
  table(
    columns: 6,
    align: (left, center, center, center, center, center),
    stroke: 0.5pt,
    inset: (x: 5pt, y: 4pt),
    table.header([*Klasa*], [*FMA: trening*], [*FMA: walidacja*], [*FMA: test*], [*FMA: razem*], [*GTZAN (test transferu)*]),
    [Classical], [265], [66], [53], [384], [100],
    [Hip-Hop], [270], [57], [57], [384], [100],
    [Jazz], [269], [58], [57], [384], [99],
    [Pop], [268], [59], [57], [384], [100],
    [Rock], [269], [57], [58], [384], [100],
    [*Razem*], [*1341*], [*297*], [*282*], [*1920*], [*499*],
    [Liczba wykonawców (FMA)], [570], [129], [106], [805], [–],
  ),
  caption: [Zbiory danych i podział. FMA-medium: podział rozłączny względem wykonawców, 70/15/15; GTZAN: wyłącznie ocena końcowa bez dotrenowywania. Liczności z manifestów danych.],
) <tab:podzial>


Manifest danych FMA zawiera 1341 nagrań treningowych, natomiast modele uczono na 1340 (suma macierzy pomyłek na zbiorze treningowym); jedno nagranie nie zostało zatem uwzględnione w treningu. // TODO: sprawdzić przyczynę (np. błąd dekodowania pliku mp3)
W zbiorze GTZAN klasa Jazz liczy 99 fragmentów, ponieważ jeden plik nie został wczytany; ocenie podlega 499 fragmentów.

=== Podejście klasyczne: cechy akustyczne i drzewo decyzyjne

Dla każdego 30-sekundowego nagrania wyznaczono wektor *129 cech akustycznych* (@tab:cechy) przy użyciu biblioteki librosa. Cechy ramkowe (MFCC, chroma, kontrast i charakterystyki widmowe, ZCR, RMS) zagregowano po czasie do średniej i odchylenia standardowego, a tempo jest pojedynczą wartością dla całego nagrania. Delty MFCC opisują szybkość zmian współczynników w czasie.

#figure(
  table(
    columns: 4,
    align: (left, left, center, left),
    stroke: 0.5pt,
    inset: (x: 5pt, y: 4pt),
    table.header([*Grupa cech*], [*Statystyki*], [*Liczba cech*], [*Co opisuje*]),
    [MFCC], [20 współczynników × (średnia, odch. std.)], [40], [barwa dźwięku],
    [Delty MFCC], [20 współczynników × (średnia, odch. std.)], [40], [zmiany barwy w czasie],
    [Chroma], [12 klas wysokości × (średnia, odch. std.)], [24], [harmonia, skala],
    [Kontrast widmowy], [7 pasm × (średnia, odch. std.)], [14], [różnica szczytów i dolin widma],
    [Centroid widmowy], [średnia, odch. std.], [2], [„jasność” dźwięku],
    [Szerokość pasma], [średnia, odch. std.], [2], [rozrzut widma],
    [Roll-off widmowy], [średnia, odch. std.], [2], [zakres częstotliwości zawierający większość energii],
    [ZCR (zero-crossing rate)], [średnia, odch. std.], [2], [szumowość, perkusyjność],
    [RMS], [średnia, odch. std.], [2], [energia (głośność)],
    [Tempo], [1 wartość], [1], [tempo utworu (BPM)],
    [*Razem*], [], [*129*], [],
  ),
  caption: [Cechy akustyczne na wejściu drzewa decyzyjnego (wektor o wymiarze 129 dla każdego 30-sekundowego nagrania). Statystyki liczone są po ramkach czasowych całego nagrania.],
) <tab:cechy>


Drzewo decyzyjne wybiera próg podziału dla pojedynczej cechy, więc jest niewrażliwe na monotoniczne skalowanie cech i nie wymaga ich standaryzacji; cechy podawano na wejście w postaci surowej. // TODO: potwierdzić, że do cech DT nie stosowano StandardScaler
Hiperparametry drzewa wybrano przeszukiwaniem siatki 5 × 4 = 20 kombinacji (`max_depth` ∈ \{3, 5, 8, 12, brak\}, `min_samples_leaf` ∈ \{1, 5, 10, 20\}) według macro-F1 na zbiorze walidacyjnym. Najlepsza okazała się kombinacja `max_depth = 8`, `min_samples_leaf = 20` (walidacyjne macro-F1 0,612), dająca drzewo o 41 liściach. Macro-F1 na zbiorze treningowym wynosi 0,706, a na testowym 0,602, więc nadmierne dopasowanie jest umiarkowane. Uczenie drzewa jest deterministyczne, dlatego trzy ziarna dają identyczny model.

=== Podejście głębokie: spektrogramy i sieć CNN

*Reprezentacja wejściowa.* Wejściem sieci jest mel-spektrogram nagrania w skali decybelowej (log-amplituda), traktowany jak jednokanałowy obraz: oś pionowa odpowiada pasmom skali mel (częstotliwość), pozioma – kolejnym ramkom czasowym. Taka reprezentacja zachowuje strukturę czasowo-częstotliwościową, której wektor uśrednionych cech nie zawiera: widoczne są m.in. harmoniczne dźwięków instrumentów, uderzenia perkusji i zmiany w czasie. // TODO: podać parametry spektrogramu z kodu (częstotliwość próbkowania, n_fft, hop, liczba pasm mel, liczba ramek T)

*Normalizacja.* Wartości spektrogramu standaryzowano globalnie: x' = (x − μ) / σ, gdzie μ = −52,026 dB, a σ = 19,114 dB. Te same stałe zastosowano do wszystkich zbiorów i we wszystkich uruchomieniach. // TODO: potwierdzić, że μ i σ policzono wyłącznie na zbiorze treningowym
Standaryzacja ujednolica skalę wejścia i przyspiesza zbieżność uczenia, a zastosowanie stałych z jednego źródła zapobiega przeciekowi informacji ze zbiorów testowych.

*Architektura.* Sieć składa się z czterech bloków konwolucyjnych (filtry 3×3 o liczbie kanałów 32, 64, 128 i 128, normalizacja wsadowa, ReLU i MaxPool), globalnego pooling-u, warstwy dropout (0,4) i warstwy liniowej z pięcioma wyjściami, po której następuje softmax (@fig:cnn-arch). Zestawienie warstw i liczby ich parametrów podaje @tab:warstwy; łącznie sieć ma 241 605 parametrów uczonych. // TODO: porównać schemat z kodem modelu (typ pooling-u, położenie dropout); liczba parametrów 241 605 zgadza się z podaną konfiguracją konwolucyjną i liniową

#figure(
  image("grafika/architektura_cnn.png", width: 100%),
  caption: [Struktura sieci CNN klasyfikującej mel-spektrogramy.],
) <fig:cnn-arch>

#figure(
  table(
    columns: 2,
    align: (left, center),
    stroke: 0.5pt,
    inset: (x: 5pt, y: 4pt),
    table.header([*Warstwa*], [*Parametry uczone*]),
    [Conv 3×3, 1 → 32 + BatchNorm], [384],
    [Conv 3×3, 32 → 64 + BatchNorm], [18 624],
    [Conv 3×3, 64 → 128 + BatchNorm], [74 112],
    [Conv 3×3, 128 → 128 + BatchNorm], [147 840],
    [Global pooling + Dropout (0,4)], [0],
    [Linear 128 → 5], [645],
    [*Razem*], [*241 605*],
  ),
  caption: [Warstwy sieci CNN i liczba parametrów (po 4 blokach konwolucyjnych: ReLU i MaxPool).],
) <tab:warstwy>


*Trening.* Sieć uczono optymalizatorem Adam z harmonogramem współczynnika uczenia typu cosine annealing. Hiperparametry zestawiono w @tab:hiperparametry. Early stopping monitoruje macro-F1 na zbiorze walidacyjnym, a do oceny używany jest model z epoki o najwyższym walidacyjnym macro-F1. Trening jednego ziarna trwał od 71 do 144 sekund na karcie GPU.

#figure(
  table(
    columns: 2,
    align: (left, center),
    stroke: 0.5pt,
    inset: (x: 5pt, y: 4pt),
    table.header([*Hiperparametr*], [*Wartość*]),
    [Optymalizator], [Adam],
    [Początkowy współczynnik uczenia], [5·10⁻⁴],
    [Harmonogram uczenia], [cosine annealing, `T_max` = 120 epok],
    [Zanik wag (weight decay)], [10⁻⁴],
    [Dropout], [0,4],
    [Rozmiar paczki], [32],
    [Maks. liczba epok], [120],
    [Early stopping], [macro-F1 walidacyjne, cierpliwość 24 epoki],
    [Liczba parametrów], [241 605],
    [Ziarna losowości], [0, 1, 2],
  ),
  caption: [Hiperparametry treningu sieci CNN (konfiguracja końcowa).],
) <tab:hiperparametry>


=== Miary i ocena

Miarą główną jest macro-F1; raportowano ponadto dokładność (accuracy), F1 dla każdej klasy i macierze pomyłek. Do oceny istotności różnic zastosowano sparowany bootstrap na przykładach testowych (2000 powtórzeń, 95% przedział percentylowy różnicy macro-F1 między CNN a drzewem). Bootstrap uwzględnia wyłącznie zmienność wynikającą z liczby nagrań testowych; zmienność związaną z inicjalizacją i przebiegiem treningu opisuje odchylenie standardowe z trzech ziaren.

== Trzy serie eksperymentów CNN

Sieć CNN trenowano w trzech kolejnych seriach uruchomień (A, B, C), z których każda obejmuje ziarna 0, 1 i 2. Serie różnią się protokołem uczenia: współczynnikiem uczenia, maksymalną liczbą epok i cierpliwością early stopping (@tab:historia); pozostałe hiperparametry (Adam, paczka 32, dropout 0,4, zanik wag 10⁻⁴, cosine annealing) i architektura były takie same. Seria C jest konfiguracją końcową opisaną w @tab:hiperparametry i to ona służy do weryfikacji kryteriów i hipotezy; serie A i B pokazują, jak protokół wpływał na jakość i stabilność wyników. Drzewo decyzyjne jest identyczne w każdej serii.

#figure(
  table(
    columns: 7,
    align: (left, center, center, center, center, center, center),
    stroke: 0.5pt,
    inset: (x: 5pt, y: 4pt),
    table.header([*Konfig.*], [*lr*], [*Maks. epok*], [*Cierpliwość*], [*Wybrana epoka (ziarna 0, 1, 2)*], [*macro-F1 FMA*], [*macro-F1 GTZAN*]),
    [A], [0,001], [40], [8], [3, 9, 13], [0,622 ± 0,055], [0,548 ± 0,061],
    [B], [0,0005], [40], [12], [34, 40, 37], [0,690 ± 0,018], [0,676 ± 0,017],
    [C (końcowa)], [0,0005], [120], [24], [64, 24, 52], [0,663 ± 0,004], [0,737 ± 0,010],
  ),
  caption: [Trzy kolejne konfiguracje protokołu uczenia CNN. Pozostałe hiperparametry (Adam, paczka 32, dropout 0,4, zanik wag 10⁻⁴, cosine annealing) były takie same.],
) <tab:historia>


== Przebieg uczenia sieci CNN

@fig:krzywe-A, @fig:krzywe-B i @fig:krzywe-C przedstawiają dla każdej serii i ziarna krzywe uczenia: funkcję straty i dokładność na zbiorze treningowym oraz walidacyjnym, a także przebieg współczynnika uczenia. Pionowa linia oznacza epokę wybraną przez early stopping.

#figure(image("grafika/krzywe_A.png", width: 100%), caption: [Krzywe uczenia CNN, seria A (lr = 10⁻³, cierpliwość 8): strata, dokładność i współczynnik uczenia dla ziaren 0, 1 i 2.]) <fig:krzywe-A>

*Seria A.* Trening zakończył się po 11, 17, 21 epokach (ziarna 0, 1, 2), a wybrano epoki 3, 9, 13. Strata treningowa w chwili zatrzymania wciąż malała, natomiast walidacyjne macro-F1 i strata skaczą z epoki na epokę (@fig:krzywe-A). Cierpliwość 8 epok reaguje na ten szum, dlatego modele wybrane w ziarnach 0 i 1 pochodzą z wczesnych etapów treningu (epoki 3 i 9). Współczynnik uczenia w momencie zatrzymania wynosił od 50% do 85% wartości początkowej.

#figure(image("grafika/krzywe_B.png", width: 100%), caption: [Krzywe uczenia CNN, seria B (lr = 5·10⁻⁴, cierpliwość 12, 40 epok).]) <fig:krzywe-B>

*Seria B.* Wszystkie ziarna wykorzystały cały limit 40 epok (wybrane epoki: 34, 40, 37), więc zatrzymaniem był limit, a nie early stopping. Współczynnik uczenia dochodzi do wartości poniżej 1% początkowej, czyli harmonogram został przebyty prawie w całości (@fig:krzywe-B).

#figure(image("grafika/krzywe_C.png", width: 100%), caption: [Krzywe uczenia CNN, seria C (konfiguracja końcowa: lr = 5·10⁻⁴, cierpliwość 24, do 120 epok).]) <fig:krzywe-C>

*Seria C.* Trening zakończył się po 88, 48, 76 epokach, a wybrano epoki 64, 24, 52 (@fig:krzywe-C). Strata i dokładność treningowa zmieniają się płynnie i w przybliżeniu monotonicznie: w ostatniej epoce dokładność treningowa wynosi 0,90, 0,78, 0,86 (ziarna 0, 1, 2), a w epoce wybranej 0,83, 0,72, 0,82. Krzywe walidacyjne są natomiast silnie zaszumione (zbiór walidacyjny liczy 297 nagrań), a dokładność walidacyjna w ostatniej epoce (0,69, 0,63, 0,67) jest niższa niż w epoce wybranej (0,74, 0,72, 0,71). Rosnąca z czasem różnica między krzywymi treningowymi a walidacyjnymi wskazuje na stopniowe przeuczanie, które early stopping ogranicza, wybierając model z najwyższym walidacyjnym macro-F1.

*Adaptacja współczynnika uczenia.* We wszystkich seriach zapisane wartości współczynnika uczenia pokrywają się z wzorem cosine annealing, lr(t) = 0,5 · lr₀ · (1 + cos(π t / `T_max`)), przy czym `T_max` wynosi 40 (seria A), 40 (B) i 120 epok (C), a maksymalne odchylenie od wzoru jest rzędu 10⁻¹⁸. Harmonogram jest więc *z góry zadany* i nie reaguje na przebieg walidacji: parametry redukcji przy braku poprawy (`sched_patience`, `sched_factor`) oraz krokowej (`step_size`) występują w konfiguracji, ale nie były używane. W serii C early stopping przerywa trening przed końcem harmonogramu: w ostatniej epoce współczynnik uczenia wynosił jeszcze 0,88, 3,33, 1,54 · 10⁻⁴ (ziarna 0, 1, 2), czyli od 18% do 67% wartości początkowej. Sieć nie weszła więc w końcową fazę uczenia z małym krokiem, w której walidacyjne macro-F1 mogłoby się ustabilizować. Hipoteza, że wysoki współczynnik uczenia przyczynia się do szumu krzywych walidacyjnych, jest zgodna z obserwacjami, ale nie została sprawdzona osobnym eksperymentem.

W kolejnych seriach A → B → C zmieniano jednocześnie współczynnik uczenia (z 10⁻³ na 5·10⁻⁴), maksymalną liczbę epok i cierpliwość. Rozrzut wyników między ziarnami zmalał: odchylenie standardowe macro-F1 na FMA spadło z 0,055 (A) przez 0,018 (B) do 0,004 (C), a średnie macro-F1 wzrosło z 0,622 do 0,690 i 0,663; nie rozdzielono jednak wpływu poszczególnych zmian. Seria B dała nieco wyższą średnią na FMA niż C (0,690 wobec 0,663), a C – wyższą na GTZAN (0,737 wobec 0,676). Różnicy na FMA nie interpretujemy, ponieważ zbiór testowy jest mały (por. ograniczenia na końcu rozdziału).

#figure(
  table(
    columns: 6,
    align: (left, center, center, center, center, center),
    stroke: 0.5pt,
    inset: (x: 5pt, y: 4pt),
    table.header([*Seria*], [*macro-F1 CNN, FMA*], [*macro-F1 CNN, GTZAN*], [*CNN − DT, FMA (95% PU)*], [*CNN − DT, GTZAN (95% PU)*], [*Odch. std. ≤ 0,03?*]),
    [A], [0,622 ± 0,055], [0,548 ± 0,061], [+0,021 \[−0,037; 0,077\]], [+0,033 \[−0,009; 0,074\]], [nie],
    [B], [0,690 ± 0,018], [0,676 ± 0,017], [+0,089 \[0,030; 0,146\]], [+0,161 \[0,114; 0,205\]], [tak],
    [C (końcowa)], [0,663 ± 0,004], [0,737 ± 0,010], [+0,062 \[0,008; 0,120\]], [+0,222 \[0,180; 0,265\]], [tak],
  ),
  caption: [Porównanie trzech serii uruchomień CNN. Drzewo decyzyjne: macro-F1 0,602 (FMA) i 0,516 (GTZAN). Różnice liczono bootstrapem (2000 powtórzeń) dla średniej z trzech ziaren.],
) <tab:serie>


== Wyniki klasyfikacji

#figure(
  table(
    columns: 5,
    align: (left, center, center, center, center),
    stroke: 0.5pt,
    inset: (x: 5pt, y: 4pt),
    table.header([*Model / ziarno*], [*macro-F1 (FMA)*], [*accuracy (FMA)*], [*macro-F1 (GTZAN)*], [*accuracy (GTZAN)*]),
    [Drzewo decyzyjne (ziarna 0, 1, 2)], [0,602], [0,599], [0,516], [0,527],
    [CNN, ziarno 0], [0,669], [0,695], [0,749], [0,762],
    [CNN, ziarno 1], [0,659], [0,688], [0,725], [0,745],
    [CNN, ziarno 2], [0,661], [0,660], [0,738], [0,737],
    [*CNN, średnia*], [*0,663*], [*0,681*], [*0,737*], [*0,748*],
    [CNN, odch. std. macro-F1], [0,004], [–], [0,010], [–],
  ),
  caption: [Wyniki obu modeli na zbiorze testowym FMA oraz na zbiorze GTZAN. Odchylenie standardowe policzono z trzech ziaren jako odchylenie z populacji; odchylenie z próby wynosi 0,005 (FMA) i 0,012 (GTZAN).],
) <tab:wyniki-glowne>


Drzewo decyzyjne uzyskało macro-F1 równe 0,602 na FMA i 0,516 na GTZAN. Średnie macro-F1 sieci CNN wyniosło 0,663 na FMA i 0,737 na GTZAN, a wyniki poszczególnych ziaren są bardzo zbliżone (@tab:wyniki-glowne): odchylenie standardowe wynosi 0,004 na FMA i 0,010 na GTZAN. Na obu zbiorach każde z trzech uruchomień CNN przewyższa drzewo decyzyjne, przy czym na FMA przewaga jest niewielka (około 0,06), a na GTZAN duża (około 0,22). Sieć uzyskuje na GTZAN wyższe macro-F1 niż na FMA, podczas gdy drzewo – niższe. Możliwe wyjaśnienie, niesprawdzone w tej pracy, jest takie, że klasy GTZAN są wyraźniej rozdzielone (zbiór zawiera wiele fragmentów tych samych wykonawców i powtórzenia @sturm2014gtzan) niż etykiety FMA pochodzące z metadanych serwisu.

=== F1 dla poszczególnych klas

#figure(
  table(
    columns: 6,
    align: (left, center, center, center, center, center),
    stroke: 0.5pt,
    inset: (x: 5pt, y: 4pt),
    table.header([*Model / ziarno*], [*Classical*], [*Hip-Hop*], [*Jazz*], [*Pop*], [*Rock*]),
    table.cell(colspan: 6, align: left)[*FMA, zbiór testowy*],
    [Drzewo decyzyjne], [0,81], [0,72], [0,54], [0,32], [0,61],
    [CNN, ziarno 0], [0,81], [0,82], [0,68], [0,31], [0,72],
    [CNN, ziarno 1], [0,79], [0,84], [0,67], [0,27], [0,73],
    [CNN, ziarno 2], [0,77], [0,83], [0,59], [0,41], [0,71],
    [*CNN, średnia*], [*0,79*], [*0,83*], [*0,65*], [*0,33*], [*0,72*],
    table.cell(colspan: 6, align: left)[*GTZAN*],
    [Drzewo decyzyjne], [0,73], [0,61], [0,51], [0,31], [0,42],
    [CNN, ziarno 0], [0,96], [0,73], [0,90], [0,42], [0,73],
    [CNN, ziarno 1], [0,96], [0,72], [0,83], [0,39], [0,73],
    [CNN, ziarno 2], [0,94], [0,78], [0,85], [0,61], [0,52],
    [*CNN, średnia*], [*0,95*], [*0,75*], [*0,86*], [*0,47*], [*0,66*],
  ),
  caption: [F1 dla poszczególnych gatunków.],
) <tab:f1-klasy>


#figure(image("grafika/f1_klasy.png", width: 100%), caption: [F1 dla poszczególnych gatunków: drzewo decyzyjne oraz CNN (średnia ± odchylenie standardowe z trzech ziaren). Linia przerywana oznacza próg 0,50.]) <fig:f1>

Zarówno dla drzewa, jak i dla CNN najlepiej rozpoznawane są klasy Classical i Hip-Hop, a najsłabiej – Pop (@tab:f1-klasy, @fig:f1). Największy zysk CNN względem drzewa na FMA dotyczy klasy Jazz (średnie F1 0,65 wobec 0,54) i Rock (0,72 wobec 0,61), natomiast dla klasy Classical drzewo jest nieco lepsze (0,81 wobec 0,79). Klasa Pop jest rozpoznawana podobnie słabo przez oba modele (CNN 0,33, drzewo 0,32); na GTZAN CNN poprawia ją do 0,47.

=== Macierze pomyłek

@fig:cm-fma i @fig:cm-gtzan przedstawiają macierze pomyłek serii końcowej C; macierze serii A i B zebrano w @fig:cm-fma-A, @fig:cm-fma-B, @fig:cm-gtzan-A i @fig:cm-gtzan-B. Kolor odpowiada udziałowi klasy przewidzianej w wierszu klasy rzeczywistej (jasne pole – rzadka pomyłka, ciemne – częsta), a liczby podają liczności oraz udział procentowy.

#figure(image("grafika/cm_fma_C.png", width: 95%), caption: [Macierze pomyłek na zbiorze testowym FMA, seria C: drzewo decyzyjne i CNN (ziarna 0, 1, 2).]) <fig:cm-fma>

#figure(image("grafika/cm_gtzan_C.png", width: 95%), caption: [Macierze pomyłek na zbiorze GTZAN, seria C.]) <fig:cm-gtzan>

Najczęstsze pomyłki drzewa na FMA to mylenie Pop z Rock (17 z 57 nagrań) i z Hip-Hop (11) oraz Jazz z Pop (12). Sieć CNN w trzech ziarnach klasyfikuje Pop jako Rock (25, 22 i 22 z 57 nagrań), co jest jej najpoważniejszym błędem; powtarzającą się pomyłką jest także Classical klasyfikowane jako Jazz (11, 11 i 16 z 53). Dla klasy Rock sieć jest bardzo skuteczna (50–54 z 58 poprawnych), co kosztem klasy Pop ujawnia tendencję do wybierania Rock w przypadkach niejednoznacznych. Na zbiorze GTZAN najbardziej wyróżnia się mylenie Pop z Hip-Hop: dotyczy 58 ze 100 fragmentów dla drzewa oraz 53 i 50 dla CNN w ziarnach 0 i 1; w ziarnie 2 sieć rozpoznaje Pop znacznie lepiej (74 poprawne), a błąd przenosi się na klasę Rock, którą w 51 przypadkach przypisuje do Pop.

Macierze pomyłek serii A i B (@fig:cm-fma-A, @fig:cm-fma-B, @fig:cm-gtzan-A, @fig:cm-gtzan-B) pokazują ten sam wzorzec: klasa Pop jest najczęściej mylona z Rock lub Hip-Hop, a klasy Classical i Jazz między sobą. Różnice między seriami dotyczą głównie tego, które z tych błędów dominują w danym ziarnie.

#figure(image("grafika/cm_fma_A.png", width: 90%), caption: [Macierze pomyłek na zbiorze testowym FMA, seria A.]) <fig:cm-fma-A>
#figure(image("grafika/cm_fma_B.png", width: 90%), caption: [Macierze pomyłek na zbiorze testowym FMA, seria B.]) <fig:cm-fma-B>
#figure(image("grafika/cm_gtzan_A.png", width: 90%), caption: [Macierze pomyłek na zbiorze GTZAN, seria A.]) <fig:cm-gtzan-A>
#figure(image("grafika/cm_gtzan_B.png", width: 90%), caption: [Macierze pomyłek na zbiorze GTZAN, seria B.]) <fig:cm-gtzan-B>

== Ważność cech drzewa decyzyjnego

#figure(image("grafika/waznosc_cech_dt.png", width: 100%), caption: [Ważność cech drzewa decyzyjnego: permutation importance 12 najważniejszych cech (średnia z trzech ziaren, kolor – grupa cech) oraz ważność Gini zsumowana po grupach.]) <fig:waznosc>

Według permutation importance najważniejsze są: `rms_mean` (0,125, energia sygnału), `centroid_std` (0,071, zmienność centroidu widmowego), `dmfcc_std4` (0,046, zmienność delt MFCC) oraz cechy kontrastu widmowego i odchylenia standardowe MFCC (@fig:waznosc). Zsumowana ważność Gini jest największa dla delt MFCC, RMS i MFCC, a zerowa dla tempa, ZCR i szerokości pasma, które drzewo w ogóle nie wykorzystuje. Dominują zatem cechy opisujące energię i dynamikę sygnału, a nie średnie wartości MFCC ani tempo.

== Weryfikacja kryteriów sukcesu

#figure(
  table(
    columns: 5,
    align: (left, center, center, center, center),
    stroke: 0.5pt,
    inset: (x: 5pt, y: 4pt),
    table.header([*Kryterium*], [*Próg DT*], [*Wynik DT*], [*Próg CNN*], [*Wynik CNN*]),
    [macro-F1, FMA], [≥ 0,45], [0,602 ✓], [≥ 0,60], [0,663 ✓ (każde ziarno ≥ 0,659)],
    [liczba klas z F1 ≥ 0,50, FMA], [≥ 2 z 5], [4 ✓], [≥ 3 z 5], [4, 4, 4 ✓],
    [najgorsza klasa, FMA], [≥ 0,20], [0,324 ✓], [≥ 0,30], [0,331 ✓ (średnia); ziarna: 0,312; 0,274; 0,408 – ziarno 1 ✗],
    [macro-F1, GTZAN], [≥ 0,30], [0,516 ✓], [≥ 0,40], [0,737 ✓ (minimum 0,725)],
    [odch. std. macro-F1 (3 ziarna)], [≤ 0,03], [0,000 ✓], [≤ 0,03], [0,004 ✓],
  ),
  caption: [Zestawienie wyników z celami ilościowymi z @tab:cele.],
) <tab:kryteria>


Oba modele przekroczyły próg nieudanego eksperymentu (macro-F1 ≥ 0,40) zarówno na FMA, jak i na GTZAN. Drzewo spełnia wszystkie kryteria z @tab:cele. Sieć CNN spełnia wszystkie kryteria przy ocenie według średniej z ziaren, w tym kryterium powtarzalności (odchylenie standardowe 0,004 przy limicie 0,03). Jedyne odstępstwo dotyczy najgorszej klasy w ziarnie 1: F1 klasy Pop wynosi tam 0,274 przy wymaganym 0,30, podczas gdy średnia z trzech ziaren (0,331) kryterium spełnia. Zerowe odchylenie drzewa wynika z jego deterministyczności i nie świadczy o odporności na zmianę podziału danych, ponieważ podział był we wszystkich uruchomieniach ten sam.

== Weryfikacja hipotezy badawczej

#figure(
  table(
    columns: 4,
    align: (left, center, center, center),
    stroke: 0.5pt,
    inset: (x: 5pt, y: 4pt),
    table.header([*Zbiór / ziarno CNN*], [*macro-F1 CNN − DT*], [*95% przedział ufności*], [*Przedział zawiera 0?*]),
    table.cell(colspan: 4, align: left)[*FMA, zbiór testowy*],
    [ziarno 0], [+0,068], [\[0,006; 0,131\]], [nie],
    [ziarno 1], [+0,057], [\[−0,004; 0,122\]], [tak],
    [ziarno 2], [+0,060], [\[0,001; 0,126\]], [nie],
    [średnia z trzech ziaren], [+0,062], [\[0,008; 0,120\]], [nie],
    table.cell(colspan: 4, align: left)[*GTZAN*],
    [ziarno 0], [+0,234], [\[0,187; 0,282\]], [nie],
    [ziarno 1], [+0,209], [\[0,163; 0,257\]], [nie],
    [ziarno 2], [+0,223], [\[0,173; 0,272\]], [nie],
    [średnia z trzech ziaren], [+0,222], [\[0,180; 0,265\]], [nie],
  ),
  caption: [Różnica macro-F1 między siecią CNN a drzewem decyzyjnym wraz z 95% przedziałem ufności wyznaczonym metodą bootstrap (2000 powtórzeń, próbkowanie przykładów testowych).],
) <tab:bootstrap>


Hipoteza zakładała, że CNN osiągnie wyższe macro-F1 niż drzewo decyzyjne zarówno na FMA, jak i na GTZAN, przy odchyleniu standardowym nieprzekraczającym 0,03. Zgodnie z kryterium z podrozdziału 4.5 o przewadze jednej metody wnioskuje się, gdy różnica przekracza zmienność między uruchomieniami i leży poza 95% przedziałem ufności. Wyniki oceniamy następująco:

- *FMA.* Średnia różnica na korzyść CNN wynosi +0,062, a jej przedział ufności \[0,008; 0,120\] nie zawiera zera, więc przewaga jest istotna, a jednocześnie wielokrotnie większa od odchylenia standardowego CNN (0,004). Przewaga jest jednak niewielka, a dolna granica przedziału leży blisko zera; w ziarnie 1 przedział obejmuje zero (@tab:bootstrap).
- *GTZAN.* Średnia różnica wynosi +0,222, przedział \[0,180; 0,265\] leży daleko od zera, a przewaga jest istotna we wszystkich trzech ziarnach.
- *Powtarzalność.* Warunek odchylenia standardowego ≤ 0,03 jest spełniony (0,004 na FMA i 0,010 na GTZAN).

Dla porównania, w serii A różnice CNN − DT są nieistotne na obu zbiorach (FMA: +0,021, \[−0,037; 0,077\]; GTZAN: +0,033, \[−0,009; 0,074\]), a warunek powtarzalności nie jest spełniony (odch. std. 0,055), więc hipoteza nie zostałaby w niej potwierdzona. W serii B przewaga jest istotna na obu zbiorach (FMA: +0,089, \[0,030; 0,146\]; GTZAN: +0,161, \[0,114; 0,205\]) i powtarzalność jest zachowana (@tab:serie). Hipoteza badawcza została zatem dla serii końcowej potwierdzona w zakresie przyjętych kryteriów: CNN osiąga wyższe macro-F1 niż drzewo decyzyjne na obu zbiorach, a wyniki są powtarzalne. Na zbiorze głównym przewaga jest istotna statystycznie, lecz mała (około 0,06 macro-F1) i oparta na zbiorze testowym liczącym tylko 282 nagrań. Dodatkowo sprawdzono głosowanie większościowe trzech sieci (zespół, o którym mowa w podrozdziale 3.1): daje ono macro-F1 0,665 na FMA (dokładność 0,691), czyli nie poprawia wyniku w stosunku do pojedynczych uruchomień.

== Odpowiedzi na pytania badawcze

*1. Czy CNN osiąga istotnie wyższe macro-F1 niż drzewo?* Tak, na obu zbiorach, przy czym na FMA przewaga jest mała (+0,062, przedział \[0,008; 0,120\]), a na GTZAN duża (+0,222, przedział \[0,180; 0,265\]; @tab:bootstrap).

*2. Które cechy mają największy wpływ na decyzje drzewa?* Najważniejsze są cechy energii i dynamiki: `rms_mean`, `centroid_std`, odchylenia standardowe delt MFCC oraz kontrast widmowy (@fig:waznosc). Powiązanie ważności cech z konkretnymi błędami modelu nie zostało zbadane.

*3. W jakim stopniu modele generalizują się na GTZAN?* Drzewo traci 0,602 → 0,516 (spadek 0,086 macro-F1), natomiast CNN uzyskuje na GTZAN wynik wyższy niż na FMA (0,663 → 0,737). Nie oznacza to lepszej generalizacji w ścisłym sensie: GTZAN jest zbiorem łatwiejszym (patrz uwagi o powtórzeniach i wykonawcach), a zadanie transferu nie kontroluje różnic w etykietowaniu. Wniosek ostrożny: oba modele zachowują skuteczność powyżej celów (0,30 i 0,40) na danych z innego źródła, a CNN robi to wyraźnie lepiej od drzewa. Klasa Pop pozostaje najsłabsza na obu zbiorach.

*4. Jaki jest wpływ podziału rozłącznego względem wykonawców?* Dysponujemy porównaniem dla drzewa decyzyjnego (plik `comparison_pairs.csv`): macro-F1 na FMA wynosi 0,543 przy podziale losowym i 0,602 przy podziale rozłącznym. Podział losowy nie zawyżył więc wyniku drzewa, wbrew oczekiwaniu wynikającemu z pracy Flexera @flexer2007artist. Interpretacja wymaga ostrożności: podziały mają różne zbiory testowe, a przy podziale losowym 139 wykonawców występuje jednocześnie w zbiorze treningowym i testowym, więc możliwy wpływ wykonawców nie jest wykluczony, tylko niewidoczny w tych wartościach. Wartości dla CNN z tego pliku pochodzą z wcześniejszej serii uruchomień o innym protokole i nie są porównywalne z konfiguracją końcową, dlatego nie są tu przytaczane; pełna odpowiedź dla CNN wymaga ponownego uruchomienia z podziałem losowym.

== Wnioski i ograniczenia

Drzewo decyzyjne okazało się mocnym punktem odniesienia: macro-F1 równe 0,602 przekracza próg 0,45 o 0,15, a model jest deterministyczny, tani obliczeniowo i interpretowalny. Sieć CNN w konfiguracji końcowej osiąga macro-F1 0,663 na FMA i 0,737 na GTZAN, jest powtarzalna (odch. std. 0,004) i istotnie lepsza od drzewa, choć na zbiorze głównym przewaga jest niewielka. Klasa Pop jest najtrudniejsza dla obu podejść i najczęściej mylona z Rock.

Poprawie powtarzalności CNN w stosunku do serii A i B (@tab:historia, @tab:serie) towarzyszyły jednoczesne zmiany współczynnika uczenia, liczby epok i cierpliwości early stopping; ich wpływu nie rozdzielono kontrolowanym eksperymentem. Wyniki należy interpretować z uwzględnieniem ograniczeń:

- zbiór testowy FMA jest niewielki (282 nagrań, 53–58 na klasę), więc przedziały ufności są szerokie (dla macro-F1 pojedynczego modelu około ±0,05), a przewaga CNN na FMA jest tylko nieznacznie powyżej granicy istotności;
- liczba ziaren wynosi trzy, więc oszacowanie odchylenia standardowego jest niepewne, a ziarna nie zmieniały podziału danych;
- protokół uczenia CNN był modyfikowany w trzech seriach uruchomień (@tab:historia), a ich wyniki testowe były znane; wybór konfiguracji nie opierał się wyłącznie na zbiorze walidacyjnym, więc wynik testowy CNN może być nieco optymistyczny, a konfiguracja drzewa była wybierana tylko na walidacji;
- harmonogram współczynnika uczenia nie jest adaptacyjny i bywa przerywany przez early stopping przed końcem cyklu;
- etykiety FMA pochodzą z metadanych serwisu, a GTZAN ma znane wady (powtórzenia, błędne etykiety, obecność tych samych wykonawców w jednej klasie @sturm2014gtzan), dlatego wyniki na GTZAN traktujemy jako pomocniczy test transferu;
- bootstrap odzwierciedla zmienność wynikającą z doboru próbek testowych, a nie z procesu uczenia.

Naturalnymi kierunkami dalszych prac są: kontrolowany eksperyment z harmonogramem adaptacyjnym (redukcja współczynnika uczenia przy braku poprawy), zwiększenie liczby ziaren z jednoczesną zmianą podziału danych, augmentacja danych, porównanie podziału losowego i rozłącznego także dla CNN oraz zastosowanie wstępnie wytrenowanych reprezentacji (podrozdział 3.3).


== Konfiguracja końcowa (final setup)

W poprzednich podrozdziałach opisano trzy serie uruchomień CNN (A, B i C), różniące się protokołem uczenia. W każdej z nich walidacyjne macro-F1 i strata walidacyjna zmieniały się bardzo silnie z epoki na epokę, mimo że strata treningowa malała płynnie. Ten podrozdział opisuje przyczynę tej niestabilności, sposób jej usunięcia oraz konfigurację końcową (ang. _final setup_), w której wyniki ustabilizowały się. To właśnie ona jest najlepszą wersją modelu uzyskaną w pracy.

=== Niestabilność walidacji w seriach A, B i C

We wszystkich seriach walidacyjne macro-F1 wahało się w zakresie 0,29–0,74, a strata walidacyjna miała skoki do około 1,6–1,8. Zmiana parametrów regularyzacyjnych (dropout 0,4 → 0,2, zanik wag 10⁻⁴ → 5·10⁻³) i obniżenie współczynnika uczenia nie wpłynęły istotnie na ten efekt. Analiza rozkładu przewidywanych klas na zbiorze walidacyjnym (297 nagrań, po 57–66 na klasę) pokazała, że w „złych” epokach jedna klasa pochłaniała nawet 180–220 predykcji, przy czym za każdym razem była to inna klasa. Wyklucza to trudny gatunek lub wadliwy podział danych jako przyczynę: błąd nie był związany z konkretną klasą, tylko pojawiał się losowo w różnych epokach.

Niski rozrzut wyników testowych w seriach B i C (@tab:serie) nie przeczy temu obrazowi. Model wybierany przez early stopping pochodził z epoki o najwyższym walidacyjnym macro-F1, a przy tak zaszumionej walidacji bywała to epoka „szczęśliwa”, a nie rzeczywiście najlepsza. W jednej z prób pośrednich (po zmianach regularyzacji) zgłaszane wyniki testowe wynosiły 0,707, 0,697 i 0,640 (średnio około 0,68) i były obarczone takim szumem selekcji.

=== Diagnoza: statystyki BatchNorm

Postawiono hipotezę, że przyczyną są statystyki normalizacji wsadowej (BatchNorm) w trybie ewaluacji. Średnie kroczące (momentum 0,1) odzwierciedlają jedynie ostatnie kilkanaście partii treningowych i mogą nie nadążać za zmieniającymi się wagami, więc w trybie ewaluacji sieć normalizuje aktywacje innymi statystykami niż te, które odpowiadają bieżącym wagom.

Aby to zweryfikować, dla każdej epoki obliczono macro-F1 na kopii modelu, w której statystyki BatchNorm odbudowano od zera na około 1280 losowych oknach treningowych (średnia kumulatywna, bez zmiany wag). W epokach, w których surowe macro-F1 spadało do 0,29–0,41, wartość po rekalibracji pozostawała na poziomie 0,69–0,72, a po 20. epoce mieściła się stabilnie w przedziale około 0,67–0,73 dla wszystkich ziaren. Potwierdziło to, że wagi sieci były poprawne, a źródłem niestabilności były statystyki BatchNorm, a nie przeuczenie.

=== Rozwiązanie: rekalibracja BatchNorm

Rozwiązaniem jest funkcja `recal_model`, która (1) tworzy kopię modelu, (2) resetuje statystyki BatchNorm i ustawia `momentum = None` (średnia kumulatywna zamiast średniej kroczącej), (3) przełącza kopię w tryb treningowy i przepuszcza przez nią, bez gradientów i bez aktualizacji wag, 40 partii po 32 losowe okna treningowe (około 1280 okien), a następnie (4) zwraca model z odbudowanymi statystykami. Ten model jest używany do obliczania walidacyjnego macro-F1, wyboru najlepszej epoki, zapisu punktu kontrolnego oraz oceny końcowej na zbiorach testowych FMA i GTZAN. Dzięki temu early stopping wybiera epokę na podstawie metryki, która nie zależy od przypadkowego stanu statystyk BatchNorm.

=== Konfiguracja końcowa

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

=== Przebieg uczenia

Po wprowadzeniu zmian wyniki ustabilizowały się. Po 20. epoce walidacyjne macro-F1 mieści się w wąskim przedziale (0,67–0,74 dla ziarna 0, 0,65–0,74 dla ziarna 1 i 0,65–0,72 dla ziarna 2; odchylenie standardowe około 0,02), a strata walidacyjna po 10. epoce nie przekracza 0,91, wobec skoków do 1,6–1,8 w poprzednich seriach. Krzywe walidacyjne rosną w przybliżeniu monotonicznie i wypłaszczają się (@fig:final-krzywe). Early stopping zatrzymał trening po 66, 91 i 53 epokach, wybierając epoki 50, 75 i 37 (ziarna 0, 1, 2); trening jednego ziarna trwał od 112 do 188 sekund. Różnica między dokładnością treningową a walidacyjną rośnie z czasem (w epoce wybranej: 0,77 wobec 0,75, 0,84 wobec 0,75 i 0,74 wobec 0,73), co wskazuje na umiarkowane przeuczanie, które wybór najlepszej epoki ogranicza.

#figure(
  image("grafika/final_krzywe_uczenia.png", width: 100%),
  caption: [Krzywe uczenia CNN w konfiguracji końcowej (średnia z trzech ziaren, obszar zacieniowany – rozrzut między ziarnami): strata, dokładność, walidacyjne macro-F1 i współczynnik uczenia. Pionowa linia oznacza epokę 50.],
) <fig:final-krzywe>

=== Wyniki konfiguracji końcowej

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

=== Kryteria sukcesu i hipoteza badawcza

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

=== Porównanie z seriami A, B i C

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

Porównanie to ma ograniczenia. Rekalibrację BatchNorm i dostrojenie hiperparametrów wprowadzono łącznie (zmieniono też optymalizator, głowicę klasyfikującą, okna wejściowe i zanik wag), więc nie można oddzielić wkładu poszczególnych zmian w poprawie wyniku. Konfigurację dobierano iteracyjnie, a wyniki testowe poprzednich prób były znane, więc wynik testowy może być nieco optymistyczny; konfiguracja drzewa była wybierana wyłącznie na walidacji. Pozostają w mocy ograniczenia wymienione w podrozdziale „Wnioski i ograniczenia”: mały zbiór testowy FMA (282 nagrania), tylko trzy ziarna bez zmiany podziału danych oraz znane wady zbioru GTZAN.
