= Opis zmian

#figure(
  table(
    columns: (2.8cm, 1fr),
    align: (left, left),
    inset: (x: 5pt, y: 4pt),
    table.header([*Data*], [*Co zostało zmienione*]),
    [20.10.2026], [Pierwsza wersja],
    [27.10.2026], [Dodano przegląd podobnych rozwiązań i rozbudowano analizę wymagań],
    [3.11.2026], [Dodano hipotezę badawczą, zakres projektu, harmonogram, specyfikację projektu i opis wymagań],
    [18.11.2026], [Utworzono Opis wyników prac nad projektem],
    [1.12.2026], [Rozszerzono rozdział 7 o konfigurację eksperymentów (zbiory i podział, cechy DT, spektrogramy, architektura i hiperparametry CNN), krzywe uczenia, analizę harmonogramu współczynnika uczenia, kolorowe macierze pomyłek i ważność cech; zaktualizowano wyniki do końcowej konfiguracji CNN],
    [8.12.2026], [Dodano do rozdziału 7 podrozdział „Konfiguracja końcowa (final setup)”: opis niestabilności walidacji CNN w seriach A, B i C, jej diagnozę (statystyki BatchNorm), rekalibrację BatchNorm, dostrojoną konfigurację końcową, jej wyniki (kryteria sukcesu, bootstrap) oraz porównanie z seriami A–C],
    [14.12.2026], [Dodano eksperymenty na 16 klasach FMA-medium z 10 ziarnami (statystyki wyników, F1 dla klas, krzywe uczenia, macierze pomyłek, test transferu na GTZAN, ważność cech), porównanie z pracą Ma i in. (2026) i przegląd literatury o statystykach BatchNorm; podzielono rozdział 7 na trzy rozdziały (7–9), a oświadczenie o GenAI przeniesiono do rozdziału 10; uzupełniono bibliografię],
    [22.12.2026], [Dodano rozdział o fuzji CNN z modelem MERT (uczona bramka, wariant bez CNN i fuzja wymuszona 50/50, 10 ziaren, bootstrap); dotychczasowe oświadczenie o GenAI przeniesiono do rozdziału 11],
  ),
  caption: [Historia zmian],
) <tab:changelog>
