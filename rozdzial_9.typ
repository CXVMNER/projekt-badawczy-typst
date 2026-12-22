= Rozszerzenie do 16 klas i porównanie z literaturą

Zgodnie z uwagami z zajęć zadanie rozszerzono z 5 do wszystkich 16 gatunków nadrzędnych FMA-medium, liczbę ziaren zwiększono z 3 do 10, a wyniki porównano z nowszą pracą z literatury @ma2026ctgatenet. Wcześniejsze rozdziały dotyczą zadania 5-klasowego, więc ich liczby nie są bezpośrednio porównywalne z podanymi niżej.

== Dane i konfiguracja

Z każdego gatunku wzięto co najwyżej 300 nagrań. Otrzymano 3845 nagrań: 2697 treningowych, 575 walidacyjnych i 573 testowych, z podziałem 70/15/15 rozłącznym względem wykonawców. Mimo limitu zbiór pozostaje niezrównoważony: Easy Listening liczy w FMA-medium tylko 21 nagrań (2 w teście), a Blues 74 (11 w teście). Przy 16 klasach klasyfikator losowy z równym prawdopodobieństwem klas ma dokładność około 0,063.

Konfiguracja CNN odpowiada @tab:final-hiper (AdamW, lr = 3·10⁻⁴, zanik wag 5·10⁻³, do 96 epok, cierpliwość 16), z dwiema różnicami: warstwa wyjściowa ma 16 neuronów (251 176 parametrów), a w funkcji straty zastosowano wagi klas (opcja `class_weight = sqrt`). Stałe normalizacji wyznaczone dla tego zbioru to μ = −45,458 dB i σ = 16,976 dB. Dla drzewa decyzyjnego powtórzono przeszukiwanie siatki hiperparametrów. Ziarna 0–9 zmieniają przebieg uczenia, ale nie podział danych.
// TODO: potwierdzić w kodzie, że w tych uruchomieniach działała rekalibracja BatchNorm (recal_model) – zapisana konfiguracja jej nie odnotowuje
// TODO: potwierdzić definicję wag klas dla opcji sqrt

== Przebieg uczenia

Trening kończył się po 46–96 epokach, a early stopping wybierał epoki od 30 do 83 (@tab:k16-ziarna). Walidacyjne macro-F1 rośnie bez gwałtownych załamań opisanych dla serii A–C, a po 20. epoce jego odchylenie standardowe w obrębie jednego ziarna wynosi od 0,008 do 0,018 (@fig:k16-krzywe). Strata walidacyjna wypłaszcza się, podczas gdy treningowa nadal maleje, co wskazuje na stopniowe przeuczanie.

#figure(image("grafika/k16_krzywe_srednie.png", width: 100%), caption: [Krzywe uczenia CNN dla 16 klas: średnia z 10 ziaren, obszar zacieniowany – zakres od minimum do maksimum. Pokazano epoki, do których dotrwało co najmniej 5 ziaren, więc końcowa część krzywych dotyczy tylko części uruchomień.]) <fig:k16-krzywe>

#figure(image("grafika/k16_krzywe_ziarna.png", width: 100%), caption: [Strata i walidacyjne macro-F1 osobno dla każdego z 10 ziaren.]) <fig:k16-krzywe-ziarna>

== Wyniki statystyczne z 10 ziaren

#[
#show table.cell: set text(size: 8.5pt)
#show table.cell: set par(justify: false)
#figure(
  table(
    columns: 8,
    align: (left, center, center, center, center, center, center, center),
    stroke: 0.5pt,
    inset: (x: 4pt, y: 3.5pt),
    table.header([*Ziarno*], [*Epoka wybr. / ost.*], [*CNN F1 FMA*], [*CNN acc. FMA*], [*CNN F1 GTZAN*], [*DT F1 FMA*], [*DT acc. FMA*], [*DT F1 GTZAN*]),
    [0], [43 / 59], [0,390], [0,476], [0,426], [0,269], [0,321], [0,290],
    [1], [40 / 56], [0,434], [0,504], [0,426], [0,271], [0,323], [0,290],
    [2], [39 / 55], [0,426], [0,499], [0,408], [0,269], [0,321], [0,290],
    [3], [83 / 96], [0,437], [0,503], [0,433], [0,269], [0,321], [0,290],
    [4], [30 / 46], [0,398], [0,489], [0,421], [0,271], [0,323], [0,290],
    [5], [44 / 60], [0,430], [0,494], [0,414], [0,269], [0,321], [0,290],
    [6], [75 / 91], [0,425], [0,494], [0,463], [0,269], [0,326], [0,292],
    [7], [74 / 90], [0,434], [0,503], [0,439], [0,269], [0,326], [0,292],
    [8], [33 / 49], [0,440], [0,508], [0,434], [0,269], [0,321], [0,290],
    [9], [50 / 66], [0,421], [0,483], [0,462], [0,269], [0,326], [0,292],
  ),
  caption: [Wyniki dla 16 klas, ziarna 0–9. F1 oznacza macro-F1; na GTZAN liczone po 7 klasach obecnych w tym zbiorze.],
) <tab:k16-ziarna>
]

#[
#show table.cell: set text(size: 8.5pt)
#show table.cell: set par(justify: false)
#figure(
  table(
    columns: 5,
    align: (left, center, center, center, center),
    stroke: 0.5pt,
    inset: (x: 4pt, y: 3.5pt),
    table.header([*Miara*], [*CNN: średnia ± s*], [*CNN: min–maks*], [*CNN: 95% PU średniej*], [*DT: średnia ± s*]),
    [macro-F1, FMA], [0,424 ± 0,017], [0,390–0,440], [\[0,411; 0,436\]], [0,269 ± 0,001],
    [accuracy, FMA], [0,495 ± 0,010], [0,476–0,508], [\[0,488; 0,502\]], [0,323 ± 0,002],
    [ważone F1, FMA], [0,472 ± 0,016], [0,441–0,488], [\[0,460; 0,483\]], [0,317 ± 0,002],
    [macro-F1, GTZAN (7 klas)], [0,433 ± 0,018], [0,408–0,463], [\[0,420; 0,446\]], [0,290 ± 0,001],
    [accuracy, GTZAN], [0,411 ± 0,021], [0,372–0,436], [\[0,396; 0,426\]], [0,251 ± 0,001],
  ),
  caption: [Statystyki z 10 ziaren. s – odchylenie standardowe z próby; PU średniej wyznaczono z rozkładu t-Studenta (9 stopni swobody) i opisuje on wyłącznie zmienność między ziarnami.],
) <tab:k16-statystyki>
]

CNN uzyskuje na FMA macro-F1 0,424 ± 0,017 i dokładność 0,495, a drzewo 0,269 ± 0,001 i 0,323. Sieć jest lepsza w każdym z 10 ziaren, a różnica macro-F1 wynosi średnio +0,154 (od +0,121 do +0,171). Sparowany bootstrap po utworach testowych dla średniej z ziaren daje 95% przedział \[0,119; 0,190\], niezawierający zera. Odchylenie standardowe CNN mieści się w limicie 0,03.

Progi z @tab:cele ustalono dla 5 klas, więc dla 16 klas nie są miarodajne. Dla porządku: CNN przekracza próg nieudanego eksperymentu (macro-F1 ≥ 0,40), ale nie osiąga celu 0,60 ani celu dla najgorszej klasy.

== Wyniki dla poszczególnych klas i macierze pomyłek

#[
#show table.cell: set text(size: 8.5pt)
#show table.cell: set par(justify: false)
#figure(
  table(
    columns: 5,
    align: (left, center, center, center, center),
    stroke: 0.5pt,
    inset: (x: 4pt, y: 3.5pt),
    table.header([*Klasa*], [*Liczba w teście*], [*F1 CNN*], [*F1 DT*], [*Czułość CNN*]),
    [Classical], [45], [0,637 ± 0,026], [0,450 ± 0,000], [0,63],
    [Hip-Hop], [45], [0,770 ± 0,036], [0,484 ± 0,026], [0,83],
    [Jazz], [45], [0,262 ± 0,087], [0,223 ± 0,009], [0,19],
    [Pop], [45], [0,073 ± 0,054], [0,095 ± 0,047], [0,05],
    [Rock], [45], [0,568 ± 0,030], [0,298 ± 0,043], [0,62],
    [Electronic], [45], [0,552 ± 0,044], [0,237 ± 0,005], [0,59],
    [Experimental], [44], [0,410 ± 0,029], [0,286 ± 0,001], [0,45],
    [Folk], [45], [0,481 ± 0,027], [0,328 ± 0,014], [0,63],
    [Instrumental], [45], [0,244 ± 0,039], [0,201 ± 0,050], [0,26],
    [International], [45], [0,388 ± 0,043], [0,316 ± 0,045], [0,36],
    [Old-Time / Historic], [45], [0,979 ± 0,009], [0,860 ± 0,000], [1,00],
    [Country], [26], [0,326 ± 0,068], [0,264 ± 0,011], [0,38],
    [Soul-RnB], [22], [0,369 ± 0,128], [0,065 ± 0,000], [0,38],
    [Spoken], [18], [0,684 ± 0,027], [0,201 ± 0,044], [0,72],
    [Blues], [11], [0,033 ± 0,070], [0,000 ± 0,000], [0,02],
    [Easy Listening], [2], [0,000 ± 0,000], [0,000 ± 0,000], [0,00],
  ),
  caption: [F1 i czułość (ang. _recall_) dla 16 klas na zbiorze testowym FMA: średnia ± odchylenie standardowe z 10 ziaren.],
) <tab:k16-klasy>
]

Najlepiej rozpoznawane są Old-Time / Historic (F1 0,98), Hip-Hop (0,77), Spoken (0,68) i Classical (0,64). Bardzo wysoki wynik Old-Time / Historic może wynikać z cech samych nagrań archiwalnych (szum, wąskie pasmo), a nie z treści muzycznej; nie zostało to sprawdzone. Najsłabsze są Easy Listening (0,00), Blues (0,03) i Pop (0,07). Dwie pierwsze klasy mają bardzo mało przykładów, natomiast Pop ma ich tyle, co inne duże klasy (45 w teście), więc jego słabego wyniku nie tłumaczy sama liczność. Przy klasach tak małych jak Easy Listening (2 nagrania) F1 nie pozwala na wiarygodne wnioski.

#figure(image("grafika/k16_cm_cnn_fma.png", width: 100%), caption: [Znormalizowana wierszami macierz pomyłek CNN na zbiorze testowym FMA, suma z 10 ziaren.]) <fig:k16-cm-cnn>

#figure(image("grafika/k16_cm_dt_fma.png", width: 100%), caption: [Znormalizowana wierszami macierz pomyłek drzewa decyzyjnego na zbiorze testowym FMA, suma z 10 ziaren.]) <fig:k16-cm-dt>

Najczęstsze pomyłki CNN (@fig:k16-cm-cnn) to Instrumental → Folk (28% nagrań klasy) i Experimental (19%), Blues → Country (28%), Country → Folk (20%) i Rock (18%) oraz Spoken → Experimental (19%). Pop nie ma jednego dominującego błędu: rozkłada się głównie na Folk (16%), Instrumental (15%) i Electronic (10%). Kategorie takie jak Instrumental, Experimental czy International opisują inne cechy niż styl muzyczny w wąskim sensie i mogą nakładać się na pozostałe.

== Skutek zwiększenia liczby klas

#[
#show table.cell: set text(size: 8.5pt)
#show table.cell: set par(justify: false)
#figure(
  table(
    columns: 3,
    align: (left, center, center),
    stroke: 0.5pt,
    inset: (x: 4pt, y: 3.5pt),
    table.header([*Klasa*], [*CNN, 5 klas (konfiguracja końcowa, 3 ziarna)*], [*CNN, 16 klas (10 ziaren)*]),
    [Classical], [0,80], [0,64],
    [Hip-Hop], [0,85], [0,77],
    [Jazz], [0,69], [0,26],
    [Pop], [0,47], [0,07],
    [Rock], [0,74], [0,57],
  ),
  caption: [F1 na FMA dla pięciu klas z wcześniejszych eksperymentów po rozszerzeniu zadania do 16 klas. Zbiory testowe i liczba klas są różne, więc porównanie jest orientacyjne.],
) <tab:k16-piec>
]

Po rozszerzeniu zadania F1 spadło dla wszystkich pięciu pierwotnych klas, najmniej dla Hip-Hop, a najbardziej dla Jazz i Pop (@tab:k16-piec). Jazz mylony jest teraz głównie z klasami nieobecnymi w zadaniu 5-klasowym: Instrumental (17%) i International (16%).

== Test transferu na GTZAN

Z 16 klas FMA siedem ma odpowiedniki w GTZAN (699 nagrań): Classical, Hip-Hop, Jazz, Pop, Rock, Country i Blues. Model nadal wybiera spośród 16 klas. Skrypt porównujący podał macro-F1 równe 0,189 (CNN) i 0,127 (DT), ale uśrednia ono po 16 klasach, w tym 9 nieobecnych w GTZAN, które dostają F1 = 0. Dlatego w tym rozdziale podano macro-F1 po 7 obecnych klasach: 0,433 ± 0,018 dla CNN i 0,291 ± 0,001 dla drzewa.

#[
#show table.cell: set text(size: 8.5pt)
#show table.cell: set par(justify: false)
#figure(
  table(
    columns: 3,
    align: (left, center, center),
    stroke: 0.5pt,
    inset: (x: 4pt, y: 3.5pt),
    table.header([*Klasa GTZAN*], [*F1 CNN*], [*F1 DT*]),
    [Classical], [0,870 ± 0,036], [0,675 ± 0,000],
    [Hip-Hop], [0,710 ± 0,025], [0,591 ± 0,055],
    [Jazz], [0,501 ± 0,107], [0,318 ± 0,037],
    [Pop], [0,050 ± 0,022], [0,071 ± 0,024],
    [Rock], [0,465 ± 0,066], [0,160 ± 0,013],
    [Country], [0,399 ± 0,058], [0,219 ± 0,087],
    [Blues], [0,035 ± 0,039], [0,000 ± 0,000],
  ),
  caption: [F1 na zbiorze GTZAN dla siedmiu klas wspólnych z FMA (model 16-klasowy, bez dotrenowywania), 10 ziaren.],
) <tab:k16-gtzan>
]

CNN dobrze przenosi Classical (0,87) i Hip-Hop (0,71), natomiast prawie nie rozpoznaje Pop (0,05) i Blues (0,04). Macierze pomyłek obu modeli pokazują @fig:k16-cm-gtzan-cnn i @fig:k16-cm-gtzan-dt; wiersze klas nieobecnych w GTZAN są puste.

#figure(image("grafika/k16_cm_cnn_gtzan.png", width: 100%), caption: [Macierz pomyłek CNN na GTZAN, suma z 10 ziaren.]) <fig:k16-cm-gtzan-cnn>

#figure(image("grafika/k16_cm_dt_gtzan.png", width: 100%), caption: [Macierz pomyłek drzewa decyzyjnego na GTZAN, suma z 10 ziaren.]) <fig:k16-cm-gtzan-dt>

== Ważność cech drzewa decyzyjnego

W zadaniu 16-klasowym największy spadek macro-F1 po permutacji (na zbiorze walidacyjnym) dają średnia szerokość pasma, odchylenie `dmfcc_std4` i średnia energia RMS (@fig:k16-waznosc).

#figure(image("grafika/k16_waznosc_dt.png", width: 100%), caption: [Ważność cech drzewa decyzyjnego w zadaniu 16-klasowym.]) <fig:k16-waznosc>

== Porównanie z pracą Ma i in. (2026)

Ma i in. @ma2026ctgatenet proponują CT-GateNet: sieć łączącą bloki konwolucyjne z mechanizmem uwagi kanałowo-przestrzennej, koder Transformer i bramkowaną fuzję cech, z augmentacją opartą na modelu dyfuzyjnym. Model ma około 9 mln parametrów i był oceniany na GTZAN, FMA-small i FMA-medium (16 klas). Dla FMA-medium porównanie zestawiono w @tab:k16-porownanie.

#[
#show table.cell: set par(justify: false)
#figure(
  table(
    columns: 3,
    align: (left, center, center),
    stroke: 0.5pt,
    inset: (x: 5pt, y: 4pt),
    table.header([*Cecha*], [*Ma i in.*], [*Nasza CNN*]),
    [Liczba klas], [16], [16],
    [Nagrania], [FMA-medium, 25 000], [3845 (maks. 300 na klasę)],
    [Podział], [8:1:1; opisano też 10-krotną walidację krzyżową], [70/15/15, rozłączny względem wykonawców],
    [Liczba parametrów], [ok. 9 mln], [251 176],
    [Wyrównywanie klas], [undersampling, augmentacja dyfuzyjna, focal loss], [limit 300, wagi klas],
    [Accuracy], [68,50%], [49,5%],
    [Precyzja], [69,20%], [47,9% (ważona)],
    [F1], [68,80%], [47,2% (ważone); 42,4% (macro)],
  ),
  caption: [Porównanie z CT-GateNet na FMA-medium. Nasze wartości to średnie z 10 ziaren.],
) <tab:k16-porownanie>
]

Nasz wynik jest wyraźnie niższy, ale liczb nie można zestawiać wprost:

- *Rozkład klas w teście.* Oni zachowują w teście długi ogon FMA-medium, w którym Rock i Electronic to ponad połowa nagrań, a u nas duże klasy mają po 45 nagrań. Gdyby nasze czułości dla klas zważyć licznościami pełnego FMA-medium, dokładność wyniosłaby około 55,7% (± 1,6). Jest to tylko przybliżenie: nie zastępuje testu na tych samych nagraniach, a model uczono na innym rozkładzie klas.
- *Dane treningowe.* Autorzy korzystają ze znacznie większej części zbioru i z augmentacji; nasz model widział 2697 nagrań.
- *Podział.* Artykuł nie wspomina o podziale rozłącznym względem wykonawców. Jeśli go nie zastosowano, wynik może być zawyżony @flexer2007artist.
- *Rodzaj uśredniania.* W tabelach artykułu czułość jest równa dokładności, co jest własnością średniej ważonej licznościami klas. Ich F1 traktujemy więc prawdopodobnie jako ważone i nie porównujemy go z naszym macro-F1.
- *Spójność opisu.* Streszczenie podaje dla FMA-medium dokładność 69,07%, a tabele 68,50% (tu przyjęto wartość z tabel). Nie jest też jasne, jak połączono 10-krotną walidację krzyżową z podziałem 8:1:1.

#[
#show table.cell: set text(size: 8.5pt)
#show table.cell: set par(justify: false)
#figure(
  table(
    columns: 4,
    align: (left, center, center, center),
    stroke: 0.5pt,
    inset: (x: 4pt, y: 3.5pt),
    table.header([*Klasa*], [*Ma i in. (CT-GateNet)*], [*Nasza CNN (średnia z 10 ziaren)*], [*Różnica*]),
    [Old-Time / Historic], [1,00], [1,00], [+0,00],
    [Hip-Hop], [0,85], [0,83], [−0,02],
    [Rock], [0,84], [0,62], [−0,22],
    [Easy Listening], [0,50], [0,00], [−0,50],
    [Country], [0,29], [0,38], [+0,09],
    [Blues], [0,25], [0,02], [−0,23],
    [Pop], [0,23], [0,05], [−0,18],
  ),
  caption: [Czułość dla klas, których wartości podano w tekście artykułu @ma2026ctgatenet, FMA-medium.],
) <tab:k16-czulosc>
]

W klasach dużych, Hip-Hop i Old-Time / Historic, nasze czułości są zbliżone do wyników CT-GateNet, a dla Country nawet wyższe. Największe różnice dotyczą Easy Listening, Blues, Rock i Pop. W obu pracach Pop, Blues i Country należą do trudnych klas, a Old-Time / Historic jest rozpoznawane bezbłędnie.

Wyników na GTZAN nie porównujemy: autorzy uczą i testują model na GTZAN (podają dokładność 98,72%), a u nas GTZAN jest wyłącznie testem transferu. Ponadto zbiór ten ma znane powtórzenia i błędne etykiety @sturm2014gtzan. Ablacje z artykułu wskazują możliwe kierunki rozbudowy naszej sieci: moduł uwagi i koder Transformer poprawiały u autorów dokładność na FMA-medium o kilka punktów procentowych.

== Wnioski

Dziesięć ziaren daje znacznie pewniejszy obraz powtarzalności niż trzy: macro-F1 CNN na FMA wynosi 0,424, a 95% przedział dla średniej po ziarnach to \[0,412; 0,436\]. CNN pozostaje istotnie lepsza od drzewa również dla 16 klas. Zadanie jest jednak dużo trudniejsze niż 5-klasowe, a kilka klas jest praktycznie nierozpoznawanych.

Ograniczenia: jeden podział danych dla wszystkich ziaren, bardzo małe klasy testowe (Easy Listening, Blues), przedział bootstrap nieuwzględniający grupowania nagrań według wykonawców oraz brak porównania z literaturą w identycznym protokole. Dalsze kroki to trening na większej części FMA-medium, kilka różnych podziałów rozłącznych względem wykonawców, augmentacja rzadkich klas i eksperyment z normalizacją opisany wyżej. Fuzję CNN ze wstępnie wytrenowanym modelem MERT opisano w następnym rozdziale.
