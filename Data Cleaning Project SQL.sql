# Data Cleaning Project

# Pokazuję wszystkie dane z tabeli "layoffs" (oryginalne dane)
SELECT *
FROM layoffs;

# 1. Remove Duplicates – usuwanie duplikatów
# 2. Standardize Data – ujednolicenie danych
# 3. Handle NULL/Blank – obsługa pustych wartości
# 4. Remove Columns – usunięcie zbędnych kolumn


# Tworzę kopię oryginalnej tabeli (żeby nie popsuć oryginału)
CREATE TABLE layoffs_staging
LIKE layoffs;

# Sprawdzam, czy nowa tabela się stworzyła
SELECT *
FROM layoffs_staging;

# Wklejam dane z oryginału do kopii
INSERT layoffs_staging
SELECT *
FROM layoffs;


# 1. Remove Duplicates


SELECT *,
       ROW_NUMBER() OVER(
           PARTITION BY company, industry, total_laid_off, 
           percentage_laid_off, `date`
       ) AS row_num
FROM layoffs_staging; 

# ROW_NUMBER() nadaje numer każdemu wierszowi:
# 1 = pierwszy wiersz w grupie (zostanie),
# 2, 3... = duplikaty (do usunięcia)
# PARTITION BY grupuje po kolumnach, które mają być identyczne
# Dzięki temu widzimy, które dane się powtarzają


# Sprawdzam, które rekordy są duplikatami (row_num > 1)
WITH duplicate_cte AS (
    SELECT *,
           ROW_NUMBER() OVER(
               PARTITION BY company, location, industry, total_laid_off, 
               percentage_laid_off, `date`, stage, country, funds_raised_millions
           ) AS row_num
    FROM layoffs_staging
)
SELECT *
FROM duplicate_cte
WHERE row_num > 1;

# Ten kod tylko pokazuje duplikaty – jeszcze ich nie usuwa.


# Tworzę nową tabelę o nazwie layoffs_staging2
# To będzie nasza "czysta kopia" danych (do czyszczenia z duplikatów)
CREATE TABLE `layoffs_staging2` (
  `company` text,                  
  `location` text,                 
  `industry` text,                 
  `total_laid_off` int DEFAULT NULL,   
  `percentage_laid_off` text,          
  `date` text,                     
  `stage` text,                    
  `country` text,                  
  `funds_raised_millions` int DEFAULT NULL,  
  `row_num` INT                    
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;


# Sprawdzam, czy nowa tabela jest pusta
SELECT *
FROM layoffs_staging2;


# Wklejam dane z tabeli layoffs_staging do layoffs_staging2
# ROW_NUMBER() dodaje numer wiersza (1, 2, 3...) w ramach duplikatów
# PARTITION BY grupuje wiersze o takich samych danych,
# żeby znaleźć, które się powtarzają
INSERT INTO layoffs_staging2
SELECT *,
       ROW_NUMBER() OVER(
           PARTITION BY company, location, industry, total_laid_off,
                        percentage_laid_off, `date`, stage, country, 
                        funds_raised_millions
       ) AS row_num
FROM layoffs_staging;

# Po wykonaniu powyższego:
# tabela layoffs_staging2 ma te same dane co layoffs_staging,
# ale dodatkowo ma kolumnę row_num (1 = pierwszy, 2+ = duplikat)


# Tabela layoffs_staging2 z samymi duplikatami
SELECT *
FROM layoffs_staging2
WHERE row_num > 1;


# Usuwam duplikaty (row_num > 1 oznacza duplikat)
DELETE
FROM layoffs_staging2
WHERE row_num > 1;
# Teraz tabela layoffs_staging2 zawiera tylko unikalne rekordy

# Tabela layoffs_staging2 bez duplikatów 
SELECT *
FROM layoffs_staging2;


# 2. Standardize Data


# Usunięcie spacji z company kolumny
SELECT company, (TRIM(company))
FROM layoffs_staging2;

# Zapisanie poprawionej company kolumny
UPDATE layoffs_staging2
SET company = TRIM(company);

# Sprawdzenie Unique wartości w industry kolumnie
SELECT DISTINCT industry
FROM layoffs_staging2
ORDER BY 1;

# Sprawdzenie Crypto wartości by Crypto = CryptoCurrency
SELECT *
FROM layoffs_staging2
WHERE industry Like 'Crypto%';

# Zamiania by Crypto wartości: Crypto = CryptoCurrency (wszystkie były Crypto do EDA)
UPDATE layoffs_staging2
SET industry = 'Crypto'
WHERE industry LIKE 'Crypto%';

# Sprawdzenie czy Crupto zostało zmienione wszędzie
SELECT DISTINCT industry
FROM layoffs_staging2; 

# Sprawdzenie czy trzeba zmienic cos w location
SELECT DISTINCT location
FROM layoffs_staging2
ORDER BY 1;

# Sprawdzenie czy trzeba zmienic cos w country kolumnie
SELECT DISTINCT country
FROM layoffs_staging2
ORDER BY 1;

# Sprawdzenie Distinct country = (United States, United States.) 
# ma byc tylko United States
SELECT DISTINCT country
FROM layoffs_staging2
WHERE country LIKE 'United States%'
ORDER BY 1;

# Wciąz ( United States. )
SELECT DISTINCT country, TRIM(country)
FROM layoffs_staging2
WHERE country LIKE 'United States%'
ORDER BY 1;

# Rozwiązanie RTRIM by usunąć . za United States
SELECT DISTINCT 
    country,
    TRIM(TRAILING '.' FROM RTRIM(country))
FROM layoffs_staging2
ORDER BY 1;

# Zmienienie Update na United States aby było już dobrze
UPDATE layoffs_staging2
SET country = TRIM(TRAILING '.' FROM RTRIM(country))
WHERE country LIKE 'United States%';

# Sprawdzenie, działa zmienione
SELECT DISTINCT country
FROM layoffs_staging2
ORDER BY 1;


# Date = text, a ma byc Date = data 
SELECT `date`,
STR_TO_DATE(`date`, '%m/%d/%Y')
FROM layoffs_staging2;

# Zmienienie Update date aby byl format m/d/Y
UPDATE layoffs_staging2
SET `date` = STR_TO_DATE(`date`, '%m/%d/%Y');

# Sprawdzenie, działa zmienione
SELECT `date`
FROM layoffs_staging2;

# Ustawienie by `date` bylo data z formatu
ALTER TABLE layoffs_staging2
MODIFY COLUMN `date` DATE;

# Sprawdzenie tabeli po zmianach
SELECT *
FROM layoffs_staging2;


# 3. Handle NULL/Blank – obsługa pustych wartości


# Sprawdzenie NULL wartości w kolumnie total_laid_off i percentage_laid_off
SELECT *
FROM layoffs_staging2
WHERE total_laid_off IS NULL
AND percentage_laid_off IS NULL;

UPDATE layoffs_staging2
SET industry = NULL
WHERE industry = '';

# Sprawdzenie industry kolumny bo jest w nich NULL i puste wartości
SELECT *
FROM layoffs_staging2
WHERE industry IS NULL
OR industry = '';

# Airbnb ma pustą wartość w kolumnie industry.
# Będziemy ją wypełniać słowem "Travel", 
# bo inne rekordy tej firmy mają właśnie taką wartość.
SELECT *
FROM layoffs_staging2
WHERE company = 'Airbnb';
# -> Pokazuje wszystkie rekordy firmy "Airbnb".
#    Widzimy, że w jednym wierszu "industry" jest puste (NULL lub ''),
#    a w innym wierszu tej samej firmy jest np. "Travel".


# Wybieramy dane o branży (industry) z dwóch kopii tej samej tabeli.
SELECT 
    t1.industry, 
    t2.industry, 
    t1.company, 
    t2.company
FROM layoffs_staging2 AS t1     # t1 to pierwsza kopia tabeli
JOIN layoffs_staging2 AS t2     # t2 to druga kopia tej samej tabeli
    ON t1.company = t2.company  # łączymy wiersze, które należą do tej samej firmy (company)
# Warunek: szukamy sytuacji, gdzie...
WHERE (t1.industry IS NULL OR t1.industry = '')   # w t1 branża jest pusta (czyli brak danych)
AND t2.industry IS NOT NULL;                      # a w t2 branża NIE jest pusta (czyli ta firma ma branżę w innym wierszu)
# -> Dzięki temu możemy znaleźć wszystkie firmy, które mają puste "industry" w jednym rekordzie,
#    ale mają poprawne "industry" w innym rekordzie tej samej firmy.


# Aktualizujemy dane — wypełniamy puste wartości branży.
UPDATE layoffs_staging2 AS t1
JOIN layoffs_staging2 AS t2 
    ON t1.company = t2.company  
SET t1.industry = t2.industry
WHERE t1.industry IS NULL
AND t2.industry IS NOT NULL;
# -> Dla każdej firmy:
#    Jeśli w jednym wierszu (t1) "industry" jest puste,
#    a w innym (t2) ta sama firma ma wpisane "industry",
#    to przepisz tę wartość z t2 do t1.
# -> Efekt: wszystkie wiersze dla tej samej firmy mają teraz taką samą branżę.
#    Na przykład: "Airbnb" będzie miało wszędzie "Travel".



# Bally's Interactive ma NULL values w kolumnie industry
SELECT *
FROM layoffs_staging2
WHERE company LIKE 'Bally%';

# Projekt o layoffs (zwolnieniach) wiec firmy gdzie 
# w total_laid_off i total_laid_off = NULL
# informacji o tym MOŻNA (nie trzeba) usunąć
SELECT *
FROM layoffs_staging2
WHERE total_laid_off IS NULL
AND percentage_laid_off IS NULL;

# Usuwamy NULL informacji o tym MOŻNA (nie trzeba) usunąć
DELETE 
FROM layoffs_staging2
WHERE total_laid_off IS NULL
AND percentage_laid_off IS NULL;

# Sprawdzamy, że usunięte 772 wiersze z tymi ^ firmami
SELECT *
FROM layoffs_staging2
WHERE total_laid_off IS NULL
AND percentage_laid_off IS NULL;


# 4. Remove Columns – usunięcie zbędnych kolumn


# Sprawdzamy zmienoną tabele
SELECT *
FROM layoffs_staging2;

# Usuwmay kolumne row_num bo juz nam nie potrzebna
ALTER TABLE layoffs_staging2
DROP COLUMN row_num;

# Sprawdzamy czy usunięta = Usunieta
SELECT *
FROM layoffs_staging2;


