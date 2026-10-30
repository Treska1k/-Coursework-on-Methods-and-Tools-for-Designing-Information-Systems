-- создание базы данных (если она еще не существует) и переключение на нее
DROP DATABASE IF EXISTS amd_classifier; -- Эта строчка нужна для тестирования
CREATE DATABASE IF NOT EXISTS amd_classifier;
USE amd_classifier;

-- создание справочника единиц измерения
CREATE TABLE UNITS_OF_MEASURE (
    ID_UM INT AUTO_INCREMENT PRIMARY KEY COMMENT 'Первичный ключ',
    SHORT_NAME VARCHAR(20) NOT NULL COMMENT 'Краткое наименование (например, шт.)',
    CODE VARCHAR(15) NOT NULL COMMENT 'Международный код (например, 796 по ОКЕИ)',
    NAME VARCHAR(50) NOT NULL COMMENT 'Полное наименование (например, Штука)',
    BASE_UM_ID INT COMMENT 'Ссылка на базовую единицу (NULL, если сама является базовой)',
    MULTIPLIER DECIMAL(16, 4) DEFAULT 1.0000 COMMENT 'Множитель (сколько базовых единиц в текущей)',
    
    -- код единицы измерения не может дублироваться
    CONSTRAINT uq_um_code UNIQUE (CODE),
    
    -- единица измерения может ссылаться на другую единицу измерения
    CONSTRAINT fk_base_um 
        FOREIGN KEY (BASE_UM_ID) 
        REFERENCES UNITS_OF_MEASURE (ID_UM) 
        ON DELETE RESTRICT
) COMMENT 'Справочник единиц измерения';

    
-- создание таблицы классификатора
CREATE TABLE PRODUCT_CLASSIFIER (
    ID_CLASSIFIER INT AUTO_INCREMENT PRIMARY KEY COMMENT 'Первичный ключ класса',
    MAIN_CLASSIFIER INT COMMENT 'Ссылка на родителя (NULL для самого верхнего узла "Изделия")',
    BASIC_UM INT NOT NULL COMMENT 'Ссылка на единицу измерения',
    SHORT_NAME VARCHAR(20) NOT NULL COMMENT 'Код класса (например, CPU_DESK)',
    NAME VARCHAR(100) NOT NULL COMMENT 'Полное имя',
    SORT_ORDER INT DEFAULT 0 COMMENT 'Порядок сортировки при выводе',
    
    -- внешний ключ - связь с самой собой для построения дерева
    CONSTRAINT fk_prod_class_parent 
        FOREIGN KEY (MAIN_CLASSIFIER) 
        REFERENCES PRODUCT_CLASSIFIER (ID_CLASSIFIER) 
        ON DELETE CASCADE,
        
    -- внешний ключ - связь с таблицей единиц измерения
    CONSTRAINT fk_prod_class_um
        FOREIGN KEY (BASIC_UM) 
        REFERENCES UNITS_OF_MEASURE (ID_UM) 
        ON DELETE RESTRICT,
        
	-- добавляем ограничение уникальности на короткое имя 
	CONSTRAINT uq_short_name UNIQUE (SHORT_NAME)
) COMMENT 'Классификатор';

-- создание таблицы конечной продукции
CREATE TABLE PRODUCT (
    ID_PRODUCT INT AUTO_INCREMENT PRIMARY KEY COMMENT 'Уникальный ID изделия',
    ID_CLASS INT NOT NULL COMMENT 'Ссылка на терминальный класс в дереве',
    NAME VARCHAR(150) NOT NULL COMMENT 'Название товара (например, AMD Ryzen 9 7950X)',
    ARTICLE VARCHAR(50) NOT NULL COMMENT 'Артикул (например, 100-100000514WOF)',
	ID_UM INT NOT NULL COMMENT 'Ссылка на единицу измерения',
    -- внешний ключ - привязка товара к классу
    CONSTRAINT fk_prod_class 
        FOREIGN KEY (ID_CLASS) 
        REFERENCES PRODUCT_CLASSIFIER (ID_CLASSIFIER) 
        ON DELETE CASCADE,
        
	CONSTRAINT fk_prod_um 
		FOREIGN KEY (ID_UM) 
        REFERENCES UNITS_OF_MEASURE (ID_UM),
        
	-- артикул товара не может дублироваться
    CONSTRAINT uq_product_article UNIQUE (ARTICLE)
) COMMENT 'Справочник продукции';

-- ALTER TABLE PRODUCT_CLASSIFIER ADD CONSTRAINT uq_short_name UNIQUE (SHORT_NAME);

-- создание таблицы значений перечислений
CREATE TABLE POS_ENUM (
    ID_POS INT AUTO_INCREMENT PRIMARY KEY COMMENT 'Уникальный ID значения',
    ID_ENUM INT NOT NULL COMMENT 'Ссылка на класс перечисления в классификаторе',
    SORT_NUM INT NOT NULL COMMENT 'Порядковый номер при выводе списка',
    SHORT_NAME VARCHAR(20) COMMENT 'Краткое обозначение (например, BOX)',
    NAME VARCHAR(150) COMMENT 'Полное имя значения (например, Коробочная версия)',
    DOUBLE_VAL DOUBLE COMMENT 'Вещественное значение (если нужно)',
    INT_VAL INT COMMENT 'Целочисленное значение (если нужно)',
    PIC_VAL VARCHAR(255) COMMENT 'Путь к файлу изображения (если нужно)',
    
    -- привязка значений к классу-перечислению
    CONSTRAINT fk_pos_enum_class 
        FOREIGN KEY (ID_ENUM) 
        REFERENCES PRODUCT_CLASSIFIER (ID_CLASSIFIER) 
        ON DELETE CASCADE,
        
    -- защита от дублирования порядковых номеров внутри одного перечисления
    CONSTRAINT uq_enum_num UNIQUE (ID_ENUM, SORT_NUM),
    CONSTRAINT uq_enum_short_name UNIQUE (ID_ENUM, SHORT_NAME)
) COMMENT 'Справочник значений перечислений';


-- НОВОЕ ДЛЯ РАБОТЫ 3

-- создание справочника всех возможных параметров (характеристик)
CREATE TABLE PARAMETER (
    ID_PARAM INT AUTO_INCREMENT PRIMARY KEY COMMENT 'Уникальный ID параметра',
    SHORT_NAME VARCHAR(20) NOT NULL COMMENT 'Краткое обозначение (например, h)',
    NAME VARCHAR(150) NOT NULL COMMENT 'Полное наименование (например, Высота)',
    ID_UM INT COMMENT 'Ссылка на единицу измерения (NULL для строк и перечислений)',
    ID_TYPE INT NOT NULL COMMENT 'Тип параметра (ссылка на классификатор)',

    -- защита от дублирования названий параметров
    CONSTRAINT uq_param_short_name UNIQUE (SHORT_NAME),

    -- привязка к единицам измерения 
    CONSTRAINT fk_param_um 
        FOREIGN KEY (ID_UM) 
        REFERENCES UNITS_OF_MEASURE (ID_UM) 
        ON DELETE RESTRICT,
        
    -- привязка к типу данных 
    CONSTRAINT fk_param_type 
        FOREIGN KEY (ID_TYPE) 
        REFERENCES PRODUCT_CLASSIFIER (ID_CLASSIFIER) 
        ON DELETE RESTRICT
) COMMENT 'Справочник всех возможных параметров';


-- создание таблицы привязки параметров к классам изделий (шаблон характеристик)
CREATE TABLE CLASS_PARAMETER (
    ID_CLASS INT NOT NULL COMMENT 'Ссылка на класс изделий ',
    ID_PARAM INT NOT NULL COMMENT 'Ссылка на параметр из справочника',
    SORT_ORDER INT DEFAULT 0 COMMENT 'Порядок вывода параметра в карточке товара',
    MIN_VAL DOUBLE COMMENT 'Минимальное допустимое значение (только для численных)',
    MAX_VAL DOUBLE COMMENT 'Максимальное допустимое значение (только для численных)',

    -- составной первичный ключ гарантирует, что мы не привяжем один параметр к классу дважды
    PRIMARY KEY (ID_CLASS, ID_PARAM),

    -- привязка к дереву классов изделий
    CONSTRAINT fk_class_param_class 
        FOREIGN KEY (ID_CLASS) 
        REFERENCES PRODUCT_CLASSIFIER (ID_CLASSIFIER) 
        ON DELETE CASCADE,

    -- привязка к глобальному справочнику параметров
    CONSTRAINT fk_class_param_param 
        FOREIGN KEY (ID_PARAM) 
        REFERENCES PARAMETER (ID_PARAM) 
        ON DELETE CASCADE
) COMMENT 'Шаблон параметров для классов изделий';

-- создание таблицы значений параметров для конкретных изделий
CREATE TABLE PRODUCT_PARAMETER (
    ID_PRODUCT INT NOT NULL COMMENT 'Ссылка на конкретное изделие',
    ID_PARAM INT NOT NULL COMMENT 'Ссылка на параметр',
    
    -- колоноки для хранения значений разных типов
    VAL_INT INT COMMENT 'Целое число',
    VAL_DOUBLE DOUBLE COMMENT 'Значение вещественного типа',
    VAL_STR VARCHAR(150) COMMENT 'Значение строкового типа',
    ID_ENUM_POS INT COMMENT 'Ссылка на значение перечисления (из POS_ENUM)',
    
    NOTE VARCHAR(200) COMMENT 'Дополнительное примечание',

    -- составной первичный ключ - один параметр может быть задан для товара только один раз
    PRIMARY KEY (ID_PRODUCT, ID_PARAM),

    -- если удаляем товар, все его характеристики удаляются автоматически
    CONSTRAINT fk_prod_param_product 
        FOREIGN KEY (ID_PRODUCT) 
        REFERENCES PRODUCT (ID_PRODUCT) 
        ON DELETE CASCADE,

    -- если удаляем параметр глобально, его значения пропадают у всех товаров
    CONSTRAINT fk_prod_param_param 
        FOREIGN KEY (ID_PARAM) 
        REFERENCES PARAMETER (ID_PARAM) 
        ON DELETE CASCADE,
        
    -- запрет удаления значения из справочника перечислений, если оно привязано к изделию
    CONSTRAINT fk_prod_param_enum 
        FOREIGN KEY (ID_ENUM_POS) 
        REFERENCES POS_ENUM (ID_POS) 
        ON DELETE RESTRICT
) COMMENT 'Значения параметров для определённых изделий';


-- создание таблицы состава агрегированных параметров
CREATE TABLE PARAMETER_AGGREGATE (
    ID_AGGREGATE INT NOT NULL COMMENT 'Ссылка на параметр-родитель (Сам агрегат)',
    ID_CHILD_PARAM INT NOT NULL COMMENT 'Ссылка на параметр-потомок (Компонент агрегата)',
    SORT_ORDER INT DEFAULT 0 COMMENT 'Порядок вывода компонента внутри агрегата',
    
    -- составной первичный ключ - один компонент не может быть добавлен в один агрегат дважды
    PRIMARY KEY (ID_AGGREGATE, ID_CHILD_PARAM),
    
    -- внешний ключ - привязка к родителю
    -- если удаляем сам агрегат из справочника, его состав автоматически очищается
    CONSTRAINT fk_agg_parent 
        FOREIGN KEY (ID_AGGREGATE) 
        REFERENCES PARAMETER (ID_PARAM) 
        ON DELETE CASCADE,
        
    -- внешний ключ - привязка к компоненту
    -- если удаляем базовый параметр (например, "Ширина"), 
    -- он автоматически пропадает из состава "Габаритов" (удаляется связь "Ширина" - "Габариты")
    CONSTRAINT fk_agg_child 
        FOREIGN KEY (ID_CHILD_PARAM) 
        REFERENCES PARAMETER (ID_PARAM) 
        ON DELETE CASCADE,

    -- защита от зацикливания (параметр не может включать сам себя)
    CONSTRAINT chk_no_self_reference CHECK (ID_AGGREGATE != ID_CHILD_PARAM)
) COMMENT 'Состав агрегированных параметров';

DELIMITER //
-- проверка наличия циклов
/*функция: 
1. Проверка на образование структурных циклов при перемещении класса в дереве.
вход:
  p_moved_class - ID класса, который мы хотим переместить
  p_target_parent - ID класса, куда мы хотим его переместить
выход:
  нет
эффекты:
1. Выдает исключение (SIGNAL) при попытке переместить класс сам в себя.
2. Выдает исключение (SIGNAL) при обнаружении глубокого цикла (попытка поместить класс в собственного потомка).
требования:
1. Переданные ID должны существовать в дереве (кроме целевого родителя, который может быть NULL).
*/

CREATE PROCEDURE CHECK_CYCLE(
    IN p_moved_class INT,    -- ID класса, который мы хотим переместить
    IN p_target_parent INT   -- ID класса, куда мы хотим его переместить
)
BEGIN
    DECLARE v_cycle_found INT DEFAULT 0;

    -- запрет на перемещение класса сам в себя
    IF p_moved_class = p_target_parent THEN
        SIGNAL SQLSTATE '45000' 
        SET MESSAGE_TEXT = 'Ошибка: Класс не может быть родителем самому себе!';
    END IF;

    -- поиск глубоких циклов
    -- если мы переносим в корень (NULL), цикла быть не может по определению.
    IF p_target_parent IS NOT NULL THEN
        -- рекурсивно идем вверх по дереву от целевого родителя
        WITH RECURSIVE Ancestors AS (
            -- берем целевого родителя
            SELECT ID_CLASSIFIER, MAIN_CLASSIFIER
            FROM PRODUCT_CLASSIFIER
            WHERE ID_CLASSIFIER = p_target_parent
            
            UNION ALL
            
            -- присоединяем предков MAIN_CLASSIFIER -> ID_CLASSIFIER
            SELECT c.ID_CLASSIFIER, c.MAIN_CLASSIFIER
            FROM PRODUCT_CLASSIFIER c
            JOIN Ancestors a ON c.ID_CLASSIFIER = a.MAIN_CLASSIFIER
        )
        -- считаем, встречается ли переносимый класс среди предков целевго класса
        SELECT COUNT(*) INTO v_cycle_found
        FROM Ancestors
        WHERE ID_CLASSIFIER = p_moved_class;

        -- если встречается, прерываем операцию
        IF v_cycle_found > 0 THEN
            SIGNAL SQLSTATE '45000' 
            SET MESSAGE_TEXT = 'Ошибка: Обнаружен цикл! Вы пытаетесь поместить класс внутрь его собственного потомка.';
        END IF;
    END IF;
END //


/*функция: 
2. Добавление новой вершины (класса) в иерархию классификатора.
вход:
  p_main_classifier - ID родителя (NULL для корня)
  p_id_um - ID единицы измерения
  p_short_name - уникальный код 
  p_name - полное имя класса
выход:
  нет
эффекты:
1. Рассчитывает порядок размещения (SORT_ORDER) для новой вершины.
2. Добавляет новую запись в таблицу PRODUCT_CLASSIFIER.
3. Генерирует ошибки при отсутствии ЕИ, наличии изделий у родителя или дублировании кода.
требования:
1. Указанная единица измерения должна существовать в UNITS_OF_MEASURE.
2. Целевой родительский класс не должен иметь привязанных к нему конечных изделий.
3. Короткое имя (SHORT_NAME) должно быть уникальным.
*/
-- добавление новой вершины
CREATE PROCEDURE ADD_CLASS(
    IN p_main_classifier INT,     -- ID родителя (NULL для корня)
    IN p_id_um INT,               -- ID единицы измерения
    IN p_short_name VARCHAR(20),  -- уникальный код 
    IN p_name VARCHAR(100)     -- полное имя
)
BEGIN
    DECLARE v_um_exists INT DEFAULT 0;
	DECLARE v_product_count INT DEFAULT 0; -- переменная для подсчета изделий
    DECLARE v_next_sort_order INT DEFAULT 1; -- переменная для нового порядка
    DECLARE v_root_exists INT DEFAULT 0; -- ограничение на 1 корень
    DECLARE v_final_um INT; -- переменная для итоговой ЕИ
    DECLARE v_enum_count INT DEFAULT 0;
    DECLARE v_type_count INT DEFAULT 0;
    
    
    IF p_main_classifier IS NULL THEN
        -- проверяем, есть ли уже в базе корень
        SELECT COUNT(*) INTO v_root_exists 
        FROM PRODUCT_CLASSIFIER 
        WHERE MAIN_CLASSIFIER IS NULL;

        IF v_root_exists > 0 THEN
            SIGNAL SQLSTATE '45000' 
            SET MESSAGE_TEXT = 'Ошибка: В классификаторе разрешен только один корневой класс!';
        END IF;
    END IF;
    
    
    -- определение единицы измерения
    IF p_id_um IS NULL THEN
        IF p_main_classifier IS NULL THEN
            -- если мы создаем корень, мы обязаны указать ЕИ явно
            SIGNAL SQLSTATE '45000' 
            SET MESSAGE_TEXT = 'Ошибка: Для корневого класса необходимо явно указать единицу измерения!';
        ELSE
            -- если это подкласс, берем ЕИ у родителя
            SELECT BASIC_UM INTO v_final_um 
            FROM PRODUCT_CLASSIFIER 
            WHERE ID_CLASSIFIER = p_main_classifier;
        END IF;
    ELSE
        -- если  ЕИ передали явно
        SET v_final_um = p_id_um;
    END IF;
    
    -- проверка наличия указанной единицы измерения
    SELECT COUNT(*) INTO v_um_exists 
    FROM UNITS_OF_MEASURE 
    WHERE ID_UM = v_final_um;

    IF v_um_exists = 0 THEN
        SIGNAL SQLSTATE '45000' 
        SET MESSAGE_TEXT = 'Ошибка: Указана несуществующая единица измерения!';
    END IF;

    -- нет ли у родительского класса привязанных изделий
    -- проверку делаем только если мы добавляем не в корень (p_main_classifier IS NOT NULL)
    IF p_main_classifier IS NOT NULL THEN
        SELECT COUNT(*) INTO v_product_count
        FROM PRODUCT
        WHERE ID_CLASS = p_main_classifier;

        IF v_product_count > 0 THEN
            SIGNAL SQLSTATE '45000' 
            SET MESSAGE_TEXT = 'Ошибка: Невозможно создать подкласс! К выбранному родительскому классу уже привязаны изделия.';
        END IF;
    END IF;
    
    -- проверка на то, что родитель не является справочником перечислений
    IF p_main_classifier IS NOT NULL THEN
        SELECT COUNT(*) INTO v_enum_count
        FROM POS_ENUM
        WHERE ID_ENUM = p_main_classifier;

        IF v_enum_count > 0 THEN
            SIGNAL SQLSTATE '45000' 
            SET MESSAGE_TEXT = 'Ошибка: Невозможно создать подкласс! Родительский класс является справочником перечислений.';
        END IF;
    END IF;
    
    -- проверка на то, что родитель не является типом данных для параметров
    IF p_main_classifier IS NOT NULL THEN
        SELECT COUNT(*) INTO v_type_count
        FROM PARAMETER
        WHERE ID_TYPE = p_main_classifier;

        IF v_type_count > 0 THEN
            SIGNAL SQLSTATE '45000' 
            SET MESSAGE_TEXT = 'Ошибка: Невозможно создать подкласс! Родительский класс является типом данных.';
        END IF;
    END IF;
    
    -- авторасчёт порядка
    -- мы ищем максимальный порядок среди детей именно этого родителя
    SELECT COALESCE(MAX(SORT_ORDER), 0) + 1 INTO v_next_sort_order
    FROM PRODUCT_CLASSIFIER
    WHERE (MAIN_CLASSIFIER = p_main_classifier) 
       OR (p_main_classifier IS NULL AND MAIN_CLASSIFIER IS NULL); -- защита от NULL = NULL равен False

    -- проверка уникальности обозначений (SHORT_NAME)
    BEGIN
        -- обработчик системной ошибки 1062 (Duplicate entry)
        DECLARE EXIT HANDLER FOR 1062
        BEGIN
            SIGNAL SQLSTATE '45000' 
            SET MESSAGE_TEXT = 'Ошибка: Класс с таким уникальным обозначением (SHORT_NAME) уже существует!';
        END;

        -- сели все проверки пройдены, создаем класс
        INSERT INTO PRODUCT_CLASSIFIER (MAIN_CLASSIFIER, BASIC_UM, SHORT_NAME, NAME, SORT_ORDER)
        VALUES (p_main_classifier, v_final_um, p_short_name, p_name, v_next_sort_order);
    END;
END //


/*функция: 
3.1 Удаление одного класса без удаления его подклассов.
вход:
  p_id_classifier - ID удаляемого класса
выход:
  нет
эффекты:
1. Проверяет наличие изделий, привязанных прямо к данному классу.
2. Перепривязывает все дочерние классы родителю удаляемого класса.
3. Физически удаляет только одну запись из PRODUCT_CLASSIFIER.
4. Проверяет, является ли узел корнем, и если да — разрешает удаление только при наличии ровно 1 подкласса.
требования:
1. К удаляемому классу не должны быть привязаны изделия (таблица PRODUCT).
*/
CREATE PROCEDURE DEL_CLASS(
    IN p_id_classifier INT
)
BEGIN
    DECLARE v_parent_id INT;
    DECLARE v_direct_product_count INT DEFAULT 0;
	DECLARE v_child_count INT DEFAULT 0; -- переменная для подсчета подклассов
    
    -- проверка на наличие привязанных изделий
    SELECT COUNT(*) INTO v_direct_product_count 
    FROM PRODUCT 
    WHERE ID_CLASS = p_id_classifier;

    IF v_direct_product_count > 0 THEN
        SIGNAL SQLSTATE '45000' 
        SET MESSAGE_TEXT = 'Ошибка: Нельзя удалить класс, к которому привязаны изделия!';
    END IF;

    -- получаем ID родителя для проверки на корень и последующей привязки детей
    SELECT MAIN_CLASSIFIER INTO v_parent_id 
    FROM PRODUCT_CLASSIFIER 
    WHERE ID_CLASSIFIER = p_id_classifier;

	-- защита корневого класса
    -- если мы пытаемся удалить корень
    IF v_parent_id IS NULL THEN
        -- считаем количество прямых подклассов у этого корня
        SELECT COUNT(*) INTO v_child_count
        FROM PRODUCT_CLASSIFIER
        WHERE MAIN_CLASSIFIER = p_id_classifier;

        -- если число подклассов не равно 1, блокируем удаление
        IF v_child_count != 1 THEN
            SIGNAL SQLSTATE '45000' 
            SET MESSAGE_TEXT = 'Ошибка: Корневой класс можно удалить только если у него ровно 1 потомок!';
        END IF;
    END IF;

    -- привязываем дочерние классы родителю удаляемого узла
    UPDATE PRODUCT_CLASSIFIER 
    SET MAIN_CLASSIFIER = v_parent_id 
    WHERE MAIN_CLASSIFIER = p_id_classifier;

    -- удаляем сам класс
    DELETE FROM PRODUCT_CLASSIFIER 
    WHERE ID_CLASSIFIER = p_id_classifier;
END //

/*функция: 
3.2 Каскадное удаление класса вместе со всей его веткой (подклассами).
вход:
  p_id_classifier - ID корневого класса удаляемой ветки
выход:
  нет
эффекты:
1. Удаляет указанный класс при этом промежуточные подклассы удаляются каскадно средствами БД.
2. Выдает исключение (SIGNAL) и прерывает операцию, если в ветке есть изделия.
требования:
1. Удаляемый класс и все его потомки (вложенные классы) не должны содержать записей в таблице PRODUCT.
*/
-- удаление вершины 
CREATE PROCEDURE CASCADE_DELETE_CLASS(
    IN p_id_classifier INT -- ID корневого класса удаляемой ветки
)
BEGIN
    DECLARE v_product_count INT DEFAULT 0;

	-- ищем товары в самом классе и во всех его потомках
    WITH RECURSIVE Descendants AS (
        -- базовый шаг - берем сам класс, который хотим удалить
        SELECT ID_CLASSIFIER 
        FROM PRODUCT_CLASSIFIER 
        WHERE ID_CLASSIFIER = p_id_classifier
        
        UNION ALL
        
        -- рекурсивный шаг - собираем все его подклассы
        SELECT c.ID_CLASSIFIER 
        FROM PRODUCT_CLASSIFIER c
        JOIN Descendants d ON c.MAIN_CLASSIFIER = d.ID_CLASSIFIER
    )

    -- считаем количество товаров во всех найденных классах ветки
    SELECT COUNT(*) INTO v_product_count 
    FROM PRODUCT 
    WHERE ID_CLASS IN (SELECT ID_CLASSIFIER FROM Descendants);

    IF v_product_count > 0 THEN
        -- генерируем ошибку и прерываем операцию
        SIGNAL SQLSTATE '45000' 
        SET MESSAGE_TEXT = 'Ошибка: Невозможно удалить класс! В этом классе или в его подклассах есть привязанные изделия.';
    ELSE
        -- удаляем вершину. 
        -- благодаря ON DELETE CASCADE  все промежуточные подклассы автоматически удалятся 
        DELETE FROM PRODUCT_CLASSIFIER 
        WHERE ID_CLASSIFIER = p_id_classifier;
    END IF;
END //


/*функция: 
4. Перемещение вершины (смена родителя).
вход:
  p_id_classifier - ID перемещаемого класса
  p_new_parent_id - ID новой родительского класса
выход:
  нет
эффекты:
1. Обновляет значение MAIN_CLASSIFIER у указанного класса.
2. Генерирует ошибку, если целевой класс уже содержит изделия.
требования:
1. Перемещение не должно приводить к образованию циклов (проверяется функцией CHECK_CYCLE).
2. Целевой класс не должен быть терминальным классом с изделиями.
*/
-- перемещение вершины (смена родителя)
CREATE PROCEDURE MOVE_CLASS(
    IN p_id_classifier INT, -- ID перемещаемого класса
    IN p_new_parent_id INT -- ID нового родительского класса
)
BEGIN
	DECLARE v_product_count INT DEFAULT 0;
	DECLARE v_enum_count INT DEFAULT 0;
    DECLARE v_type_count INT DEFAULT 0;

	-- проверка на образование циклов
	CALL CHECK_CYCLE(p_id_classifier, p_new_parent_id);
    
    -- проверка целевого родителя на наличие изделий
    -- если мы переносим класс не в корень базы (IS NOT NULL)
    IF p_new_parent_id IS NOT NULL THEN
        SELECT COUNT(*) INTO v_product_count
        FROM PRODUCT
        WHERE ID_CLASS = p_new_parent_id;

        IF v_product_count > 0 THEN
            SIGNAL SQLSTATE '45000' 
            SET MESSAGE_TEXT = 'Ошибка: Невозможно переместить класс! Целевой класс уже содержит изделия и не может быть родительским.';
        END IF;
    END IF;
    
    -- проверка на то, что целевой класс не является справочником перечислений
    IF p_new_parent_id IS NOT NULL THEN
        SELECT COUNT(*) INTO v_enum_count
        FROM POS_ENUM
        WHERE ID_ENUM = p_new_parent_id;

        IF v_enum_count > 0 THEN
            SIGNAL SQLSTATE '45000' 
            SET MESSAGE_TEXT = 'Ошибка: Невозможно переместить класс! Целевой класс является справочником перечислений.';
        END IF;
    END IF;
    
    -- проверка на то, что целевой класс не является типом данных
    IF p_new_parent_id IS NOT NULL THEN
        SELECT COUNT(*) INTO v_type_count
        FROM PARAMETER
        WHERE ID_TYPE = p_new_parent_id;

        IF v_type_count > 0 THEN
            SIGNAL SQLSTATE '45000' 
            SET MESSAGE_TEXT = 'Ошибка: Невозможно переместить! Целевой класс является типом данных.';
        END IF;
    END IF;
	
	-- выполняем перемещение
	UPDATE PRODUCT_CLASSIFIER
	SET MAIN_CLASSIFIER = p_new_parent_id
	WHERE ID_CLASSIFIER = p_id_classifier;
END //



/*функция: 
5. Изменение порядка размещения потомков при выводе.
вход:
  p_id_1 - ID первого класса
  p_id_2 - ID второго класса
выход:
  нет
эффекты:
1. Меняет значения колонки SORT_ORDER местами у двух выбранных вершин.
2. Прерывает операцию с ошибкой, если элементы находятся в разных классах.
требования:
1. Оба класса должны иметь одного и того же родителя (MAIN_CLASSIFIER должен совпадать).
*/
CREATE PROCEDURE SWAP_SORT_ORDER(
    IN p_id_1 INT, -- ID первого класса
    IN p_id_2 INT  -- ID второго класса
)
BEGIN
    -- переменные для сохранения текущих порядковых номеров
    DECLARE v_sort_1 INT;
    DECLARE v_sort_2 INT;
    
    -- переменные для проверки родителей
    DECLARE v_parent_1 INT;
    DECLARE v_parent_2 INT;

    -- считываем текущий порядок и родителя для первого класса
    SELECT SORT_ORDER, MAIN_CLASSIFIER 
    INTO v_sort_1, v_parent_1
    FROM PRODUCT_CLASSIFIER 
    WHERE ID_CLASSIFIER = p_id_1;

    -- считываем текущий порядок и родителя для второго класса
    SELECT SORT_ORDER, MAIN_CLASSIFIER 
    INTO v_sort_2, v_parent_2
    FROM PRODUCT_CLASSIFIER 
    WHERE ID_CLASSIFIER = p_id_2;

    -- проверяем что оба класса лежат в одном классе
    -- используем оператор <=>, чтобы корректно сравнить 
    -- корневые классы, у которых MAIN_CLASSIFIER равен NULL.
    IF NOT (v_parent_1 <=> v_parent_2) THEN
        SIGNAL SQLSTATE '45000' 
        SET MESSAGE_TEXT = 'Логическая ошибка: Нельзя менять порядок у классов из разных родительских веток!';
    END IF;

    -- выполняем обмен значениями
    UPDATE PRODUCT_CLASSIFIER 
    SET SORT_ORDER = v_sort_2 
    WHERE ID_CLASSIFIER = p_id_1;

    UPDATE PRODUCT_CLASSIFIER 
    SET SORT_ORDER = v_sort_1 
    WHERE ID_CLASSIFIER = p_id_2;

END //


/*функция: 
6. Добавление нового изделия в классификатор.
вход:
  p_id_class - ID категории, куда добавляется изделие
  p_id_um - ID единицы измерения
  p_name - название товара
  p_article - артикул товара
выход:
  нет
эффекты:
1. Добавляет новую запись в справочник PRODUCT.
2. Генерирует ошибки при неверных параметрах или если класс не терминальный.
требования:
1. Единица измерения должна существовать.
2. Категория привязки (p_id_class) должна быть терминальной (не содержать собственных подклассов).
3. Артикул изделия должен быть уникальным.
*/
-- добавление нового изделия 
CREATE PROCEDURE ADD_PRODUCT(
    IN p_id_class INT,           -- ID категории, куда добавляем
    IN p_id_um INT,				 -- ID единицы измерения
    IN p_name VARCHAR(150),      -- название товара (например, 'AMD Ryzen 9 7950X')
    IN p_article VARCHAR(50)     -- артикул
)
BEGIN
    DECLARE v_has_children INT DEFAULT 0;
    DECLARE v_final_um INT; -- переменная для итогового ID единицы измерения
    DECLARE v_um_exists INT DEFAULT 0;
    DECLARE v_enum_count INT DEFAULT 0;
    DECLARE v_type_count INT DEFAULT 0;
    
    -- определяем ЕИ
    IF p_id_um IS NULL THEN
        -- если не указана ЕИ, берем базовую ЕИ из класса
        SELECT BASIC_UM INTO v_final_um 
        FROM PRODUCT_CLASSIFIER 
        WHERE ID_CLASSIFIER = p_id_class;
    ELSE
        -- если указана 
        SET v_final_um = p_id_um;
    END IF;
    
    -- проверяем, существует ли единица измерения
    SELECT COUNT(*) INTO v_um_exists 
    FROM UNITS_OF_MEASURE 
    WHERE ID_UM = v_final_um;

    IF v_um_exists = 0 THEN
        SIGNAL SQLSTATE '45000' 
        SET MESSAGE_TEXT = 'Ошибка: Указана несуществующая единица измерения!';
    END IF;

    -- проверяем, является ли класс терминальным.
    -- ищем, есть ли в классификаторе категории, у которых текущий класс является родителем.
    SELECT COUNT(*) INTO v_has_children 
    FROM PRODUCT_CLASSIFIER 
    WHERE MAIN_CLASSIFIER = p_id_class;

    IF v_has_children > 0 THEN
        -- если у класса есть подклассы, запрещаем добавлять в него товар напрямую
        SIGNAL SQLSTATE '45000' 
        SET MESSAGE_TEXT = 'Ошибка: Изделия можно добавлять только в терминальные классы (у которых нет подкатегорий)!';
    ELSE
		-- проверяем, не является ли класс справочником перечислений
        SELECT COUNT(*) INTO v_enum_count 
        FROM POS_ENUM 
        WHERE ID_ENUM = p_id_class;

        IF v_enum_count > 0 THEN
            SIGNAL SQLSTATE '45000' 
            SET MESSAGE_TEXT = 'Ошибка: Нельзя добавлять изделия в справочник перечислений!';
        END IF;
        
        -- проверяем, не является ли класс типом данных
        SELECT COUNT(*) INTO v_type_count 
        FROM PARAMETER 
        WHERE ID_TYPE = p_id_class;

        IF v_type_count > 0 THEN
            SIGNAL SQLSTATE '45000' 
            SET MESSAGE_TEXT = 'Ошибка: Нельзя добавлять изделия в класс типов данных!';
        END IF;
        
        -- если класс терминальный и ЕИ существует, добавляем товар
        INSERT INTO PRODUCT (ID_CLASS, ID_UM, NAME, ARTICLE)
        VALUES (p_id_class, v_final_um, p_name, p_article);
    END IF;
END //


/*функция: 
7. Удаление изделия из справочника.
вход:
  p_id_product - ID удаляемого изделия
выход:
  нет
эффекты:
1. Физически удаляет строку изделия из таблицы PRODUCT.
требования:
1. Изделие должно присутствовать в базе данных.
*/
-- удаление изделия 
CREATE PROCEDURE DEL_PRODUCT(
    IN p_id_product INT -- ID удаляемого изделия
)
BEGIN
    DELETE FROM PRODUCT 
    WHERE ID_PRODUCT = p_id_product;
END //

/*функция: 
8. Перемещение изделия в другую категорию классификатора.
вход:
  p_id_product - ID перемещаемого изделия
  p_new_class_id - ID новой категории привязки
выход:
  нет
эффекты:
1. Изменяет ID_CLASS у выбранного товара.
2. Выдает исключение при попытке переноса в нетерминальный класс.
требования:
1. Целевой класс должен быть терминальным (без потомков).
*/
-- перемещение изделия в другую категорию 
CREATE PROCEDURE MOVE_PRODUCT(
    IN p_id_product INT, -- ID перемещаемого изделия
    IN p_new_class_id INT -- ID новой категории привязки
)
BEGIN
    DECLARE v_has_children INT DEFAULT 0;
    DECLARE v_enum_count INT DEFAULT 0;
    DECLARE v_type_count INT DEFAULT 0;

    -- здесь также проверяем целевой класс на терминальность перед переносом
    SELECT COUNT(*) INTO v_has_children 
    FROM PRODUCT_CLASSIFIER 
    WHERE MAIN_CLASSIFIER = p_new_class_id;
    

    IF v_has_children > 0 THEN
        SIGNAL SQLSTATE '45000' 
        SET MESSAGE_TEXT = 'Ошибка: Изделие можно перенести только в терминальный класс!';
    ELSE
		-- проверяем, не является ли целевой класс справочником перечислений
        SELECT COUNT(*) INTO v_enum_count 
        FROM POS_ENUM 
        WHERE ID_ENUM = p_new_class_id;

        IF v_enum_count > 0 THEN
            SIGNAL SQLSTATE '45000' 
            SET MESSAGE_TEXT = 'Ошибка: Изделие нельзя перенести в справочник перечислений!';
        END IF;
        
        -- проверяем, не является ли целевой класс типом данных
        SELECT COUNT(*) INTO v_type_count 
        FROM PARAMETER 
        WHERE ID_TYPE = p_new_class_id;

        IF v_type_count > 0 THEN
            SIGNAL SQLSTATE '45000' 
            SET MESSAGE_TEXT = 'Ошибка: Изделие нельзя перенести в класс типов данных!';
        END IF;
        
        UPDATE PRODUCT 
        SET ID_CLASS = p_new_class_id 
        WHERE ID_PRODUCT = p_id_product;
    END IF;
END //

/*функция: 
9. Добавление новой единицы измерения.
вход:
  p_code - международный код ЕИ
  p_short_name - краткое обозначение
  p_name - полное наименование
  p_base_um_id INT - ID базовой единицы (NULL для базовых)
  p_multiplier - можитель (например, 10 для упаковки из 10 шт)
выход:
  нет
эффекты:
1. Создает новую запись в таблице UNITS_OF_MEASURE.
2. Перехватывает системную ошибку (1062) и выдает ошибку при дублировании кода.
требования:
1. Передаваемый параметр CODE не должен уже существовать в справочнике.
*/
-- добавления единицы измерения
CREATE PROCEDURE ADD_UM(
    IN p_code VARCHAR(15),       -- международный код 
    IN p_short_name VARCHAR(20), -- краткое обозначение (шт, кг, м)
    IN p_name VARCHAR(100),       -- полное наименование (штука, килограмм, метр)
    IN p_base_um_id INT,          -- ID базовой единицы (NULL для базовых)
    IN p_multiplier DECIMAL(16,4) -- множитель (например, 10 для упаковки из 10 шт)
)
BEGIN
	DECLARE v_base_exists INT DEFAULT 0;

    -- перехватываем ошибку 1062, если  сработает UNIQUE constraint
    DECLARE EXIT HANDLER FOR 1062
    BEGIN
        SIGNAL SQLSTATE '45000' 
        SET MESSAGE_TEXT = 'Ошибка: Единица измерения с таким кодом уже существует!';
    END;
    
    -- проверяем, существует ли указанная базовая единица
    IF p_base_um_id IS NOT NULL THEN
        SELECT COUNT(*) INTO v_base_exists 
        FROM UNITS_OF_MEASURE 
        WHERE ID_UM = p_base_um_id;

        IF v_base_exists = 0 THEN
            SIGNAL SQLSTATE '45000' 
            SET MESSAGE_TEXT = 'Ошибка: Указана несуществующая базовая единица измерения!';
        END IF;
    END IF;
    
    -- вставляем данные
    INSERT INTO UNITS_OF_MEASURE (CODE, SHORT_NAME, NAME, BASE_UM_ID, MULTIPLIER)
    VALUES (p_code, p_short_name, p_name, p_base_um_id, IFNULL(p_multiplier, 1.0));
END //

/*функция: 
10. Безопасное удаление единицы измерения.
вход:
  p_id_um - ID удаляемой единицы измерения
выход:
  нет
эффекты:
1. Удаляет запись из справочника UNITS_OF_MEASURE.
2. Блокирует операцию с ошибкой, если удаляемая ЕИ где-то используется.
требования:
1. Удаляемая единица не должна быть привязана ни к одному классу (в PRODUCT_CLASSIFIER) и ни к одному изделию (в PRODUCT).
*/
-- удаления единицы измерения
CREATE PROCEDURE DEL_UM(
    IN p_id_um INT
)
BEGIN
    DECLARE v_class_count INT DEFAULT 0;
    DECLARE v_product_count INT DEFAULT 0;
	DECLARE v_derived_count INT DEFAULT 0;
    DECLARE v_param_count INT DEFAULT 0;
    
    -- проверяем, привязана ли ЕИ к классам
    SELECT COUNT(*) INTO v_class_count
    FROM PRODUCT_CLASSIFIER
    WHERE BASIC_UM = p_id_um;

    -- проверяем привязана ли ЕИ к изделиям 
    SELECT COUNT(*) INTO v_product_count
    FROM PRODUCT
    WHERE ID_UM = p_id_um;
    
    -- проверяем, ссылаются ли на эту ЕИ другие производные единицы измерения
    SELECT COUNT(*) INTO v_derived_count 
    FROM UNITS_OF_MEASURE 
    WHERE BASE_UM_ID = p_id_um;
    
    -- проверяем, привязана ли ЕИ к параметрам (характеристикам)
    SELECT COUNT(*) INTO v_param_count
    FROM PARAMETER
    WHERE ID_UM = p_id_um;

    -- если счетчик больше нуля хотя бы в одной из таблиц - прерываем операцию
    IF v_class_count > 0 OR v_product_count > 0 OR v_derived_count > 0 OR v_param_count > 0 THEN
        SIGNAL SQLSTATE '45000' 
        SET MESSAGE_TEXT = 'Ошибка: ЕИ используется в классах, товарах, параметрах или как базовая.';
    ELSE
        DELETE FROM UNITS_OF_MEASURE WHERE ID_UM = p_id_um;
    END IF;
END //


/*функция: 
11. Поиск всех потомков заданного класса вместе с изделиями (формирование полного дерева).
вход:
  p_class_id - ID исходного корневого класса
выход:
  Выборка со столбцами ID, PARENT_ID, NAME, NODE_TYPE, Level, SORT_ORDER
эффекты:
1. Формирует и выводит иерархическое представление ветки дерева в ширину (сначала классы, затем изделия).
требования:
1. Исходный класс должен существовать в базе данных.
*/
-- поиск всех потомков заданного класса 
-- находит всю ветку дерева вниз от указанного класса на любую глубину.
CREATE PROCEDURE GET_FULL_TREE(
    IN p_class_id INT 
)
BEGIN
    WITH RECURSIVE Descendants AS (
        SELECT ID_CLASSIFIER AS ID, MAIN_CLASSIFIER AS PARENT_ID, NAME, SORT_ORDER, 0 AS Level
        FROM PRODUCT_CLASSIFIER
        WHERE ID_CLASSIFIER = p_class_id
        
        UNION ALL
        
        SELECT c.ID_CLASSIFIER, c.MAIN_CLASSIFIER, c.NAME, c.SORT_ORDER, d.Level + 1
        FROM PRODUCT_CLASSIFIER c
        INNER JOIN Descendants d ON c.MAIN_CLASSIFIER = d.ID
    )
    -- 1. вывод классов
    SELECT ID, PARENT_ID, NAME, 'CLASS' AS NODE_TYPE, Level, SORT_ORDER
    FROM Descendants 
    
    UNION ALL
    
    SELECT p.ID_PRODUCT AS ID, p.ID_CLASS AS PARENT_ID, p.NAME, 'PRODUCT' AS NODE_TYPE, d.Level + 1 AS Level, 999 AS SORT_ORDER
    FROM PRODUCT p
    INNER JOIN Descendants d ON p.ID_CLASS = d.ID
    
    UNION ALL

    SELECT e.ID_POS AS ID, e.ID_ENUM AS PARENT_ID, e.NAME, 'ENUM_VAL' AS NODE_TYPE, d.Level + 1 AS Level, e.SORT_NUM AS SORT_ORDER
    FROM POS_ENUM e
    INNER JOIN Descendants d ON e.ID_ENUM = d.ID
    
    ORDER BY Level, NODE_TYPE, SORT_ORDER;
END //

/*функция: 
12. Поиск всех родителей заданного класса для построения пути от корня.
вход:
  p_class_id - ID целевого класса
выход:
  Выборка со столбцами ID_CLASSIFIER, MAIN_CLASSIFIER, SHORT_NAME, NAME, Level
эффекты:
1. Рекурсивно строит и выводит путь от корня до целевого класса.
2. Целевой класс не выводится в результирующем наборе (только его предки).
требования:
1.Существование целевого класса
*/
-- поиск всех родителей заданного класса
CREATE PROCEDURE GET_CLASS_PARENTS(
    IN p_class_id INT -- ID целевого класса
)
BEGIN
    WITH RECURSIVE Ancestors AS (
        -- выбираем сам текущий класс
        SELECT ID_CLASSIFIER, MAIN_CLASSIFIER, SHORT_NAME, NAME, 0 AS Level
        FROM PRODUCT_CLASSIFIER
        WHERE ID_CLASSIFIER = p_class_id
        
        UNION ALL
        
        -- идем вверх, присоединяя родителя к текущему классу
        SELECT 
            c.ID_CLASSIFIER, c.MAIN_CLASSIFIER, c.SHORT_NAME, c.NAME,
            a.Level - 1 -- уровень предков уходит в минус
        FROM PRODUCT_CLASSIFIER c
        INNER JOIN Ancestors a ON c.ID_CLASSIFIER = a.MAIN_CLASSIFIER
    )
    -- выводим результат от корня  к запрошенному классу
    -- конструкция WHERE исключает сам искомый класс из списка вывода предков
    SELECT * FROM Ancestors 
    WHERE ID_CLASSIFIER != p_class_id
    ORDER BY Level ASC;
END //

/*функция: 
13. Поиск всех родителей для конкретного изделия.
вход:
  p_product_id - ID целевого изделия
выход:
  Выборка со столбцами ID_CLASSIFIER, MAIN_CLASSIFIER, SHORT_NAME, NAME, Level
эффекты:
1. Рекурсивно выстраивает путь от корня классификатора до прямого родительского класса, в котором лежит указанный товар.
требования:
1. Изделие должно существовать в справочнике PRODUCT.
*/
-- поиск всех родителей изделия
CREATE PROCEDURE GET_PRODUCT_PARENTS(
    IN p_product_id INT -- ID целевого изделия
)
BEGIN
    WITH RECURSIVE Ancestors AS (
        -- находим класс, к которому напрямую привязано изделие
        SELECT 
            c.ID_CLASSIFIER, c.MAIN_CLASSIFIER, c.SHORT_NAME, c.NAME, 
            0 AS Level
        FROM PRODUCT p
        INNER JOIN PRODUCT_CLASSIFIER c ON p.ID_CLASS = c.ID_CLASSIFIER
        WHERE p.ID_PRODUCT = p_product_id
        
        UNION ALL
        
        -- рекурсивный шаг - идем вверх, присоединяя родителей к текущему классу
        SELECT 
            c.ID_CLASSIFIER, c.MAIN_CLASSIFIER, c.SHORT_NAME, c.NAME,
            a.Level - 1 -- уровень родителей уходит в минус
        FROM PRODUCT_CLASSIFIER c
        INNER JOIN Ancestors a ON c.ID_CLASSIFIER = a.MAIN_CLASSIFIER
    )
    -- сортируем от корня к классу, в котором лежит изделие
    SELECT * FROM Ancestors 
    ORDER BY Level ASC;
END //


/*функция: 
14. Поиск всех терминальных классов внутри заданной ветки.
вход:
  p_class_id - ID исходного класса
выход:
  Выборка со столбцами ID_CLASSIFIER, SHORT_NAME, NAME
эффекты:
1. Находит всех потомков на любой глубине и выводит только листья дерева.
требования:
1. Исходный класс должен существовать.
*/
-- поиск всех терминальных классов заданного класса 
-- находит всех потомков, но оставляет только листья (у которых нет своих детей).
CREATE PROCEDURE GET_TERMINAL_CLASSES(
    IN p_class_id INT -- ID исходного класса
)
BEGIN
    WITH RECURSIVE Descendants AS (
        SELECT ID_CLASSIFIER, MAIN_CLASSIFIER, SHORT_NAME, NAME
        FROM PRODUCT_CLASSIFIER
        WHERE ID_CLASSIFIER = p_class_id
        
        UNION ALL
        
        SELECT c.ID_CLASSIFIER, c.MAIN_CLASSIFIER, c.SHORT_NAME, c.NAME
        FROM PRODUCT_CLASSIFIER c
        INNER JOIN Descendants d ON c.MAIN_CLASSIFIER = d.ID_CLASSIFIER
    )
    -- используем LEFT JOIN с самой же таблицей классов, 
    -- чтобы найти те узлы, на которые никто не ссылается как на MAIN_CLASSIFIER
    SELECT d.ID_CLASSIFIER, d.SHORT_NAME, d.NAME
    FROM Descendants d
    LEFT JOIN PRODUCT_CLASSIFIER child ON d.ID_CLASSIFIER = child.MAIN_CLASSIFIER
    LEFT JOIN POS_ENUM e ON d.ID_CLASSIFIER = e.ID_ENUM
    LEFT JOIN PARAMETER p_type ON d.ID_CLASSIFIER = p_type.ID_TYPE
    WHERE child.ID_CLASSIFIER IS NULL 
      AND e.ID_POS IS NULL -- исключаем классы, в которых лежат значения перечислений
      AND p_type.ID_PARAM IS NULL; -- исключаем классы, выступающие как типы данных
END //


/*функция: 
15. Поиск всех изделий, принадлежащих заданному классу или любым его потомкам.
вход:
  p_class_id - ID исходного класса для поиска
выход:
  Выборка со столбцами ID_PRODUCT, ARTICLE, PRODUCT_NAME, CLASS_NAME
эффекты:
1. Собирает полный перечень товаров, физически лежащих в любых потомках выбранного класса.
требования:
1. Исходный класс должен существовать в классификаторе.
*/
-- поиск всех изделий заданного класса 
CREATE PROCEDURE GET_PRODUCTS_BY_CLASS(
    IN p_class_id INT -- ID исходного класса для поиска
)
BEGIN
    -- находим все ID классов в заданной ветке
    WITH RECURSIVE Descendants AS (
        SELECT ID_CLASSIFIER, NAME AS CLASS_NAME
        FROM PRODUCT_CLASSIFIER
        WHERE ID_CLASSIFIER = p_class_id
        
        UNION ALL
        
        SELECT c.ID_CLASSIFIER, c.NAME
        FROM PRODUCT_CLASSIFIER c
        INNER JOIN Descendants d ON c.MAIN_CLASSIFIER = d.ID_CLASSIFIER
    )
    -- делаем JOIN с таблицей продукции
    SELECT 
        p.ID_PRODUCT, 
        p.ARTICLE, 
        p.NAME AS PRODUCT_NAME, 
        d.CLASS_NAME,
        d.ID_CLASSIFIER
    FROM PRODUCT p
    INNER JOIN Descendants d ON p.ID_CLASS = d.ID_CLASSIFIER;
END //


/*функция: 
16. Глобальная диагностика дерева классификатора на наличие структурных циклов.
вход:
  нет
выход:
  Выборка со столбцами ID Ошибочного класса, Имя, Зацикленный путь
эффекты:
1. Выполняет обход всего дерева и выводит список узлов, образующих циклы, вместе с точным путем возникновения цикла.
2. При отсутствии циклов возвращает пустой набор данных.
требования:
1. Отсутствуют. 
*/
-- диагностика всего дерева на наличие циклов
CREATE PROCEDURE DIAGNOSE_CYCLES()
BEGIN
    WITH RECURSIVE CycleDetector AS (
        -- берем абсолютно все классы как стартовые точки
        -- формируем строку-путь оборачивая ID в запятые
        SELECT 
            ID_CLASSIFIER, 
            MAIN_CLASSIFIER, 
            NAME,
            CAST(CONCAT(',', ID_CLASSIFIER, ',') AS CHAR(1000)) AS Path,
            0 AS IsCycle
        FROM PRODUCT_CLASSIFIER
        
        UNION ALL
        
        -- шаг рекурсии спускаемся к потомкам
        SELECT 
            c.ID_CLASSIFIER, 
            c.MAIN_CLASSIFIER, 
            c.NAME,
            -- добавляем текущий ID в путь (например, ",5,8,")
            CONCAT(d.Path, c.ID_CLASSIFIER, ','),
            
            -- ищем текущий ID в уже пройденном пути
            -- LOCATE вернет позицию > 0, если совпадение найдено
            LOCATE(CONCAT(',', c.ID_CLASSIFIER, ','), d.Path) > 0
        FROM PRODUCT_CLASSIFIER c
        INNER JOIN CycleDetector d ON c.MAIN_CLASSIFIER = d.ID_CLASSIFIER
        -- продолжаем спуск только если цикл еще не найден
        WHERE d.IsCycle = 0
    )
    -- показываем только те узлы, которые зациклены
    -- используем DISTINCT, так как один цикл может быть найден с разных стартовых точек
    SELECT DISTINCT 
        ID_CLASSIFIER AS 'ID Ошибочного класса', 
        NAME AS 'Имя', 
        Path AS 'Зацикленный путь'
    FROM CycleDetector
    WHERE IsCycle = 1;
END //


/*функция: 
17. Разделение существующего класса на два новых подкласса.
вход:
  p_id_class - ID разделяемого класса
  p_id_um_1 - ЕИ для 1-го класса (NULL для наследования от родителя)
  p_short_name_1 - уникальный код 1-го нового класса
  p_name_1 - полное имя 1-го нового класса
  p_id_um_2 - ЕИ для 2-го класса (NULL для наследования от родителя)
  p_short_name_2 - уникальный код 2-го нового класса
  p_name_2 - полное имя 2-го нового класса
выход:
  нет
эффекты:
1. Определяет итоговые ЕИ для новых классов: берет либо p_id_um_x, либо BASIC_UM родителя.
2. Создает два новых дочерних класса внутри указанного класса.
3. Автоматически переносит все изделия и подклассы исходного класса в 1-й новый класс.
требования:
1. Разделяемый класс должен существовать.
2. Новые коды SHORT_NAME должны быть уникальными.
*/
CREATE PROCEDURE SPLIT_CLASS(
    IN p_id_class INT, -- ID разделяемого класса
    IN p_id_um_1 INT,    -- ЕИ для 1-го класса (NULL для наследования от родителя)        
    IN p_short_name_1 VARCHAR(20), -- уникальный код 1-го нового класса
    IN p_name_1 VARCHAR(100), -- полное имя 1-го нового класса
    IN p_id_um_2 INT,           --   ЕИ для 2-го класса (NULL для наследования от родителя)
    IN p_short_name_2 VARCHAR(20), -- уникальный код 2-го нового класса
    IN p_name_2 VARCHAR(100) -- полное имя 2-го нового класса
)
BEGIN
    DECLARE v_parent_um INT;
    DECLARE v_final_um_1 INT;
    DECLARE v_final_um_2 INT;
    DECLARE v_new_class_1_id INT;
    DECLARE v_new_class_2_id INT;
    DECLARE v_class_exists INT DEFAULT 0;
	DECLARE v_main_classifier INT;
    DECLARE v_enum_count INT DEFAULT 0;
    DECLARE v_type_count INT DEFAULT 0;

    -- проверка уникальности имен
    DECLARE EXIT HANDLER FOR 1062
    BEGIN
        SIGNAL SQLSTATE '45000' 
        SET MESSAGE_TEXT = 'Ошибка: Один из кодов (SHORT_NAME) уже существует!';
    END;

    -- проверка существования и получение родительской ЕИ
	SELECT COUNT(*), MAX(BASIC_UM), MAX(MAIN_CLASSIFIER) 
	INTO v_class_exists, v_parent_um, v_main_classifier
	FROM PRODUCT_CLASSIFIER 
	WHERE ID_CLASSIFIER = p_id_class;
    
    -- запрет на разделение корня
	IF v_main_classifier IS NULL THEN
		SIGNAL SQLSTATE '45000' 
		SET MESSAGE_TEXT = 'Ошибка: Нельзя разделять корневой класс классификатора!';
	END IF;

    IF v_class_exists = 0 THEN
        SIGNAL SQLSTATE '45000' 
        SET MESSAGE_TEXT = 'Ошибка: Разделяемый класс не найден!';
    END IF;
    
    -- проверка на то, что разделяемый класс не является справочником перечислений
    SELECT COUNT(*) INTO v_enum_count 
    FROM POS_ENUM 
    WHERE ID_ENUM = p_id_class;

    IF v_enum_count > 0 THEN
        SIGNAL SQLSTATE '45000' 
        SET MESSAGE_TEXT = 'Ошибка: Справочники перечислений нельзя разделять на подклассы!';
    END IF;
    
    -- проверка на то, что разделяемый класс не является типом данных
    SELECT COUNT(*) INTO v_type_count 
    FROM PARAMETER 
    WHERE ID_TYPE = p_id_class;

    IF v_type_count > 0 THEN
        SIGNAL SQLSTATE '45000' 
        SET MESSAGE_TEXT = 'Ошибка: Классы типов данных нельзя разделять на подклассы!';
    END IF;
    
    -- если параметр p_id_um_1 или _2 равен NULL, берем ЕИ у родителя
    SET v_final_um_1 = COALESCE(p_id_um_1, v_parent_um);
    SET v_final_um_2 = COALESCE(p_id_um_2, v_parent_um);

    -- создание новых классов
    INSERT INTO PRODUCT_CLASSIFIER (MAIN_CLASSIFIER, BASIC_UM, SHORT_NAME, NAME, SORT_ORDER)
    VALUES (p_id_class, v_final_um_1, p_short_name_1, p_name_1, 1);
    SET v_new_class_1_id = LAST_INSERT_ID();

    INSERT INTO PRODUCT_CLASSIFIER (MAIN_CLASSIFIER, BASIC_UM, SHORT_NAME, NAME, SORT_ORDER)
    VALUES (p_id_class, v_final_um_2, p_short_name_2, p_name_2, 2);
    SET v_new_class_2_id = LAST_INSERT_ID();

    -- перенос данных в главный класс (v_new_class_1_id)
    UPDATE PRODUCT_CLASSIFIER
    SET MAIN_CLASSIFIER = v_new_class_1_id
    WHERE MAIN_CLASSIFIER = p_id_class
      AND ID_CLASSIFIER NOT IN (v_new_class_1_id, v_new_class_2_id);

    -- перенос изделий
    UPDATE PRODUCT
    SET ID_CLASS = v_new_class_1_id
    WHERE ID_CLASS = p_id_class;

END //


/*функция: 
18. Получение текстового описания преобразования единицы измерения.
вход:
  p_id_um - ID единицы измерения
выход:
  Строка с правилом преобразования (например, "1000 * кг")
эффекты:
1. Читает множитель и базовую единицу из справочника.
2. Формирует строку преобразования с отсечением лишних нулей.
требования:
1. Единица измерения должна существовать в таблице UNITS_OF_MEASURE.
*/
CREATE FUNCTION GET_UM_CONVERSION(
    p_id_um INT
) RETURNS VARCHAR(100)
READS SQL DATA
BEGIN
    DECLARE v_multiplier DECIMAL(16,4);
    DECLARE v_base_id INT;
    DECLARE v_base_name VARCHAR(20);
    DECLARE v_short_name VARCHAR(20);
    DECLARE v_result VARCHAR(100);

    -- получаем данные запрошенной ЕИ
    SELECT MULTIPLIER, BASE_UM_ID, SHORT_NAME 
    INTO v_multiplier, v_base_id, v_short_name
    FROM UNITS_OF_MEASURE 
    WHERE ID_UM = p_id_um;

    -- если передан несуществующий ID
    IF v_short_name IS NULL THEN
        RETURN 'Ошибка: ЕИ не найдена';
    END IF;

    -- если это базовая единица (ссылка на родителя NULL)
    IF v_base_id IS NULL THEN
        SET v_result = CONCAT('1 * ', v_short_name, ' (Базовая)');
    ELSE
        -- получаем короткое обозначение базовой единицы
        SELECT SHORT_NAME INTO v_base_name 
        FROM UNITS_OF_MEASURE 
        WHERE ID_UM = v_base_id;
        
        -- формируем строку. 
        -- (v_multiplier + 0) нужен тобы отсечь пустые нули
        SET v_result = CONCAT((v_multiplier + 0), ' * ', v_base_name);
    END IF;

    RETURN v_result;
END //


-- НОВЫЕ МЕТОДЫ

/*функция: 
19. Добавление нового значения (позиции) для перечисления.
вход:
  p_id_enum - ID класса перечисления в классификаторе
  p_short_name - краткое обозначение (например, BOX)
  p_name - полное имя значения
  p_double_val - вещественное значение (передать NULL, если не нужно)
  p_int_val - целочисленное значение (передать NULL, если не нужно)
  p_pic_val - путь к файлу изображения (передать NULL, если не нужно)
выход:
  нет
эффекты:
1. Автоматически рассчитывает следующий порядковый номер (SORT_NUM).
2. Выдает ошибку, если указанный класс перечисления не существует.
3. Добавляет новое значение пересичления
*/
CREATE PROCEDURE ADD_ENUM_VAL(
    IN p_id_enum INT,
    IN p_short_name VARCHAR(20),
    IN p_name VARCHAR(150),
    IN p_double_val DOUBLE,
    IN p_int_val INT,
    IN p_pic_val VARCHAR(255)
)
BEGIN
    DECLARE v_enum_exists INT DEFAULT 0;
    DECLARE v_next_sort_num INT DEFAULT 1;
	DECLARE v_duplicate_name INT DEFAULT 0;
    DECLARE v_has_children INT DEFAULT 0;
    DECLARE v_product_count INT DEFAULT 0;
    
    -- проверяем, существует ли указанный класс перечисления в БД
    SELECT COUNT(*) INTO v_enum_exists 
    FROM PRODUCT_CLASSIFIER 
    WHERE ID_CLASSIFIER = p_id_enum;

    IF v_enum_exists = 0 THEN
        SIGNAL SQLSTATE '45000' 
        SET MESSAGE_TEXT = 'Ошибка: Указанный класс перечисления не найден в справочнике PRODUCT_CLASSIFIER!';
    END IF;
    
    -- проверяем, является ли класс терминальным (нет ли у него подкатегорий)
    SELECT COUNT(*) INTO v_has_children 
    FROM PRODUCT_CLASSIFIER 
    WHERE MAIN_CLASSIFIER = p_id_enum;

    IF v_has_children > 0 THEN
        SIGNAL SQLSTATE '45000' 
        SET MESSAGE_TEXT = 'Ошибка: Значения перечислений можно добавлять только в терминальные классы (не имеющие подкатегорий)!';
    END IF;
    
    -- проверяем, нет ли в этом классе привязанных изделий
    SELECT COUNT(*) INTO v_product_count 
    FROM PRODUCT 
    WHERE ID_CLASS = p_id_enum;

    IF v_product_count > 0 THEN
        SIGNAL SQLSTATE '45000' 
        SET MESSAGE_TEXT = 'Ошибка: Значения перечислений нельзя добавлять в класс, содержащий изделия!';
    END IF;
    
    IF p_short_name IS NOT NULL THEN
        SELECT COUNT(*) INTO v_duplicate_name
        FROM POS_ENUM
        WHERE ID_ENUM = p_id_enum 
          AND SHORT_NAME = p_short_name;

        IF v_duplicate_name > 0 THEN
            SIGNAL SQLSTATE '45000' 
            SET MESSAGE_TEXT = 'Ошибка: В данном перечислении уже существует значение с таким кратким обозначением (SHORT_NAME)!';
        END IF;
    END IF;

    -- автоматический расчет следующего порядкового номера
    -- ищем максимальный SORT_NUM среди всех текущих позиций этого перечисления.
    SELECT COALESCE(MAX(SORT_NUM), 0) + 1 INTO v_next_sort_num
    FROM POS_ENUM
    WHERE ID_ENUM = p_id_enum;

    -- вставка данных
    INSERT INTO POS_ENUM (
        ID_ENUM, 
        SORT_NUM, 
        SHORT_NAME, 
        NAME, 
        DOUBLE_VAL, 
        INT_VAL, 
        PIC_VAL
    ) VALUES (
        p_id_enum, 
        v_next_sort_num, 
        p_short_name, 
        p_name, 
        p_double_val, 
        p_int_val, 
        p_pic_val
    );
END //


/*функция: 
20. Удаление значения (позиции) перечисления.
вход:
  p_id_pos - уникальный ID удаляемого значения (ID_POS)
выход:
  нет
эффекты:
1. Физически удаляет строку из справочника значений перечислений (POS_ENUM).
2. Выдает ошибку, если значение с таким ID не найдено.
*/
CREATE PROCEDURE DEL_ENUM_VAL(
    IN p_id_pos INT
)
BEGIN
    DECLARE v_pos_exists INT DEFAULT 0;

    -- проверяем, существует ли удаляемое значение
    SELECT COUNT(*) INTO v_pos_exists
    FROM POS_ENUM
    WHERE ID_POS = p_id_pos;

    IF v_pos_exists = 0 THEN
        SIGNAL SQLSTATE '45000' 
        SET MESSAGE_TEXT = 'Ошибка: Значение перечисления с таким ID не найдено!';
    ELSE
        -- удаляем значение из таблицы
        DELETE FROM POS_ENUM 
        WHERE ID_POS = p_id_pos;
    END IF;
END //


/*функция: 
21. Изменение порядка вывода значений внутри одного перечисления.
вход:
  p_id_pos_1 - ID первого значения (ID_POS)
  p_id_pos_2 - ID второго значения (ID_POS)
выход:
  нет
эффекты:
1. Меняет значения колонки SORT_NUM местами у двух выбранных позиций.
2. Выдает ошибку, если элементы не найдены.
3. Блокирует операцию с ошибкой, если элементы принадлежат разным перечислениям.
*/
CREATE PROCEDURE SWAP_ENUM_VAL(
    IN p_id_pos_1 INT,
    IN p_id_pos_2 INT
)
BEGIN
    -- переменные для хранения текущего перечисления и номера первого элемента
    DECLARE v_enum_1 INT;
    DECLARE v_sort_1 INT;
    
    -- переменные для второго элемента
    DECLARE v_enum_2 INT;
    DECLARE v_sort_2 INT;

    -- считываем данные первого элемента
    SELECT ID_ENUM, SORT_NUM INTO v_enum_1, v_sort_1
    FROM POS_ENUM 
    WHERE ID_POS = p_id_pos_1;

    -- считываем данные второго элемента
    SELECT ID_ENUM, SORT_NUM INTO v_enum_2, v_sort_2
    FROM POS_ENUM 
    WHERE ID_POS = p_id_pos_2;

    -- проверка на существование элементов
    -- если хотя бы один элемент не найден, переменная останется NULL
    IF v_enum_1 IS NULL OR v_enum_2 IS NULL THEN
        SIGNAL SQLSTATE '45000' 
        SET MESSAGE_TEXT = 'Ошибка: Один или оба указанных элемента перечисления не найдены!';
    END IF;

    -- проверка принадлежности к одному классу перечисления
    IF v_enum_1 != v_enum_2 THEN
        SIGNAL SQLSTATE '45000' 
        SET MESSAGE_TEXT = 'Ошибка: Нельзя менять местами значения из разных справочников перечислений!';
    END IF;

    -- выполняем обмен номерами 
    -- присваеваем отрицательное значение первому элементу, освобождая его старый номер
    UPDATE POS_ENUM 
    SET SORT_NUM = -1 
    WHERE ID_POS = p_id_pos_1;

    -- записываем номер первого элемента во второй
    UPDATE POS_ENUM 
    SET SORT_NUM = v_sort_1 
    WHERE ID_POS = p_id_pos_2;

    -- присваеваем первому элементу номер второго
    UPDATE POS_ENUM 
    SET SORT_NUM = v_sort_2 
    WHERE ID_POS = p_id_pos_1;

END //


/*функция: 
22. Получение списка всех значений для конкретного перечисления.
вход:
  p_id_enum - ID класса перечисления (ID_CLASSIFIER)
выход:
  Выборка со столбцами ID_POS, SORT_NUM, SHORT_NAME, NAME, DOUBLE_VAL, INT_VAL, PIC_VAL
эффекты:
1. Возвращает полный список позиций, отсортированный в правильном порядке (по SORT_NUM).
*/
CREATE PROCEDURE GET_ENUM_LIST(
    IN p_id_enum INT
)
BEGIN
    SELECT 
        ID_POS, 
        SORT_NUM, 
        SHORT_NAME, 
        NAME, 
        DOUBLE_VAL, 
        INT_VAL, 
        PIC_VAL
    FROM POS_ENUM
    WHERE ID_ENUM = p_id_enum
    ORDER BY SORT_NUM ASC;
END //


/*функция: 
23. Редактирование существующего значения перечисления.
вход:
  p_id_pos - уникальный ID редактируемого значения (ID_POS)
  p_name - новое полное имя значения (NAME)
  p_double_val - новое вещественное значение (DOUBLE_VAL)
  p_int_val - новое целочисленное значение (INT_VAL)
  p_pic_val - новый путь к файлу изображения (PIC_VAL)
выход:
  нет
эффекты:
1. Обновляет описательные и численные характеристики значения в таблице POS_ENUM.
2. Проверяет существование записи перед выполнением операции.
требования:
1. Значение с указанным ID_POS должно существовать в таблице.
*/
CREATE PROCEDURE EDIT_ENUM_VAL(
    IN p_id_pos INT,
    IN p_name VARCHAR(150),
    IN p_double_val DOUBLE,
    IN p_int_val INT,
    IN p_pic_val VARCHAR(255)
)
BEGIN
    DECLARE v_exists INT DEFAULT 0;

    -- проверка существования записи
    SELECT COUNT(*) INTO v_exists 
    FROM POS_ENUM 
    WHERE ID_POS = p_id_pos;

    IF v_exists = 0 THEN
        SIGNAL SQLSTATE '45000' 
        SET MESSAGE_TEXT = 'Ошибка: Значение перечисления для редактирования не найдено!';
    ELSE
        -- обновление полей
        UPDATE POS_ENUM
        SET 
            NAME = p_name,
            DOUBLE_VAL = p_double_val,
            INT_VAL = p_int_val,
            PIC_VAL = p_pic_val
        WHERE ID_POS = p_id_pos;
    END IF;
END //


/*функция: 
24. Очистка списка значений (удаление всех позиций из POS_ENUM).
Сам класс-справочник при этом остается в базе данных пустым.
вход:
  p_id_enum - ID перечисления
выход:
  нет
*/
CREATE PROCEDURE CLEAR_ENUM_VALUES(
    IN p_id_enum INT
)
BEGIN
    -- сотрет все позиции, принадлежащие этому классу
    DELETE FROM POS_ENUM 
    WHERE ID_ENUM = p_id_enum;
END //

/*функция: 
25. Вывод списка всех классов (справочников), у которых есть хотя бы одно значение перечисления.
вход:
  нет
выход:
  Выборка со столбцами ID_CLASSIFIER, SHORT_NAME, NAME, ENUM_COUNT
эффекты:
1. Ищет классы в PRODUCT_CLASSIFIER, у которых есть связанные записи в POS_ENUM.
2. Классы с пустыми списками перечислений игнорируются.
3. Дополнительно выводит количество позиций в каждом найденном справочнике.
*/
CREATE PROCEDURE GET_CLASSES_WITH_ENUMS()
BEGIN
    SELECT 
        c.ID_CLASSIFIER, 
        c.SHORT_NAME, 
        c.NAME,
        COUNT(e.ID_POS) AS ENUM_COUNT
    FROM PRODUCT_CLASSIFIER c
    -- INNER JOIN строго те классы, для которых не нашлось ни одной пары
    INNER JOIN POS_ENUM e ON c.ID_CLASSIFIER = e.ID_ENUM
    GROUP BY 
        c.ID_CLASSIFIER, 
        c.SHORT_NAME, 
        c.NAME
    ORDER BY 
        c.NAME ASC;
END //


-- НОВЫЕ ПРОЦЕДУРЫ ДЛЯ РАБОТЫ 3

/*функция: 
26. Добавление нового параметра в глобальный справочник характеристик.
вход:
  p_short_name - уникальный код параметра (например 'H')
  p_name - полное читаемое имя (например, 'Высота')
  p_id_um - ID единицы измерения (NULL, если ЕИ не нужна - например, для цвета или типа поставки)
  p_id_type - ID класса из PRODUCT_CLASSIFIER, который определяет тип данных 
выход:
  нет
эффекты:
1. Создает новую запись в таблице PARAMETER.
2. Проверяет существование единицы измерения (если передана).
3. Проверяет существование типа параметра.
4. Выдает ошибку при попытке создать дубликат короткого имени (SHORT_NAME).
*/
CREATE PROCEDURE ADD_PARAMETER(
    IN p_short_name VARCHAR(20),
    IN p_name VARCHAR(150),
    IN p_id_um INT,
    IN p_id_type INT
)
BEGIN
    DECLARE v_um_exists INT DEFAULT 0;
    DECLARE v_type_exists INT DEFAULT 0;

    -- обработчик ошибки 1062 (нарушение уникальности UNIQUE KEY)
    DECLARE EXIT HANDLER FOR 1062
    BEGIN
        SIGNAL SQLSTATE '45000' 
        SET MESSAGE_TEXT = 'Ошибка: Параметр с таким кратким обозначением (SHORT_NAME) уже существует!';
    END;

    -- проверка существования единицы измерения (если она передана)
    IF p_id_um IS NOT NULL THEN
        SELECT COUNT(*) INTO v_um_exists 
        FROM UNITS_OF_MEASURE 
        WHERE ID_UM = p_id_um;

        IF v_um_exists = 0 THEN
            SIGNAL SQLSTATE '45000' 
            SET MESSAGE_TEXT = 'Ошибка: Указана несуществующая единица измерения!';
        END IF;
    END IF;

    -- проверка существования типа параметра
    -- тип параметра должен ссылаться на реально существующий класс в классификаторе
    SELECT COUNT(*) INTO v_type_exists 
    FROM PRODUCT_CLASSIFIER 
    WHERE ID_CLASSIFIER = p_id_type;

    IF v_type_exists = 0 THEN
        SIGNAL SQLSTATE '45000' 
        SET MESSAGE_TEXT = 'Ошибка: Указан несуществующий тип параметра (ID_TYPE не найден в классификаторе)!';
    END IF;

    -- вставка данных
    INSERT INTO PARAMETER (SHORT_NAME, NAME, ID_UM, ID_TYPE)
    VALUES (p_short_name, p_name, p_id_um, p_id_type);

END //


/*функция: 
27. Привязка существующего параметра к классу изделий (формирование шаблона характеристик).
вход:
  p_id_class - ID папки-класса из PRODUCT_CLASSIFIER
  p_id_param - ID параметра из глобального справочника PARAMETER
  p_min_val - Минимальное допустимое значение (NULL, если нет ограничения или параметр текстовый)
  p_max_val - Максимальное допустимое значение (NULL, если нет ограничения или параметр текстовый)
выход:
  нет
эффекты:
1. Проверяет существование класса и параметра.
2. Проверяет логику лимитов (min не может быть больше max).
3. Автоматически высчитывает порядковый номер (SORT_ORDER) для вывода в интерфейсе.
4. Создает привязку. Если параметр уже привязан к этому классу, просто обновляет его лимиты (без ошибки).
*/
CREATE PROCEDURE BIND_PARAM_TO_CLASS(
    IN p_id_class INT,
    IN p_id_param INT,
    IN p_min_val DOUBLE,
    IN p_max_val DOUBLE
)
BEGIN
    DECLARE v_class_exists INT DEFAULT 0;
    DECLARE v_param_exists INT DEFAULT 0;
    DECLARE v_next_sort_order INT DEFAULT 1;

    -- проверка существования класса изделий
    SELECT COUNT(*) INTO v_class_exists 
    FROM PRODUCT_CLASSIFIER 
    WHERE ID_CLASSIFIER = p_id_class;

    IF v_class_exists = 0 THEN
        SIGNAL SQLSTATE '45000' 
        SET MESSAGE_TEXT = 'Ошибка: Указанный класс изделий не найден в классификаторе!';
    END IF;

    -- проверка существования параметра
    SELECT COUNT(*) INTO v_param_exists 
    FROM PARAMETER 
    WHERE ID_PARAM = p_id_param;

    IF v_param_exists = 0 THEN
        SIGNAL SQLSTATE '45000' 
        SET MESSAGE_TEXT = 'Ошибка: Указанный параметр не найден в справочнике!';
    END IF;

    -- проверка логики ограничений 
    IF p_min_val IS NOT NULL AND p_max_val IS NOT NULL AND p_min_val > p_max_val THEN
        SIGNAL SQLSTATE '45000' 
        SET MESSAGE_TEXT = 'Ошибка: Минимальное значение не может быть больше максимального!';
    END IF;

    -- автоматическое вычисление следующего порядкового номера
    -- ищем максимальный номер только внутри текущего класса
    SELECT COALESCE(MAX(SORT_ORDER), 0) + 1 INTO v_next_sort_order
    FROM CLASS_PARAMETER
    WHERE ID_CLASS = p_id_class;

    -- вставка или обновление
    -- если связка (ID_CLASS, ID_PARAM) уже существует, сработает составной ключ таблицы.
    -- вместо ошибки, база просто перезапишет лимиты.
    INSERT INTO CLASS_PARAMETER (ID_CLASS, ID_PARAM, SORT_ORDER, MIN_VAL, MAX_VAL)
    VALUES (p_id_class, p_id_param, v_next_sort_order, p_min_val, p_max_val)
    AS new_vals 
    ON DUPLICATE KEY UPDATE 
        MIN_VAL = new_vals.MIN_VAL,
        MAX_VAL = new_vals.MAX_VAL;

END //

/*функция: 
28. Копирование структуры (шаблона) параметров от родительского класса к классу-потомку.
вход:
  p_parent_class_id - ID класса-родителя
  p_child_class_id - ID класса-потомка
выход:
  нет
эффекты:
1. Проверяет существование обоих классов в классификаторе.
2. Массово копирует все параметры, привязанные к родителю, в таблицу CLASS_PARAMETER для потомка.
3. Сохраняет оригинальные лимиты (MIN_VAL, MAX_VAL) и порядок сортировки (SORT_ORDER).
4. Использует INSERT IGNORE для защиты от дубликатов (если у потомка уже есть этот параметр, он не перезаписывается).
*/
CREATE PROCEDURE INHERIT_CLASS_PARAMS(
    IN p_parent_class_id INT,
    IN p_child_class_id INT
)
BEGIN
    DECLARE v_parent_exists INT DEFAULT 0;
    DECLARE v_child_exists INT DEFAULT 0;

    -- проверка существования родительского класса
    SELECT COUNT(*) INTO v_parent_exists 
    FROM PRODUCT_CLASSIFIER 
    WHERE ID_CLASSIFIER = p_parent_class_id;

    IF v_parent_exists = 0 THEN
        SIGNAL SQLSTATE '45000' 
        SET MESSAGE_TEXT = 'Ошибка: Класс-родитель не найден в классификаторе!';
    END IF;

    -- проверка существования дочернего класса
    SELECT COUNT(*) INTO v_child_exists 
    FROM PRODUCT_CLASSIFIER 
    WHERE ID_CLASSIFIER = p_child_class_id;

    IF v_child_exists = 0 THEN
        SIGNAL SQLSTATE '45000' 
        SET MESSAGE_TEXT = 'Ошибка: Класс-потомок не найден в классификаторе!';
    END IF;

    -- массовое копирование параметров
    -- INSERT IGNORE гарантирует, что если у потомка уже есть привязка к конкретному параметру,
    -- запрос просто проигнорирует дубликат.
    INSERT IGNORE INTO CLASS_PARAMETER (ID_CLASS, ID_PARAM, SORT_ORDER, MIN_VAL, MAX_VAL)
    SELECT 
        p_child_class_id,   -- подставляем ID класса-потомка
        ID_PARAM,           -- берем ID параметра у родителя
        SORT_ORDER,         -- копируем порядок вывода
        MIN_VAL,            -- копируем минимальное ограничение
        MAX_VAL             -- копируем максимальное ограничение
    FROM CLASS_PARAMETER
    WHERE ID_CLASS = p_parent_class_id;

END //


/*функция: 
29. Инициализация пустых значений параметров для нового изделия.
вход:
  p_id_product - ID только что созданного изделия (из таблицы PRODUCT)
выход:
  нет
эффекты:
1. Находит, к какому классу принадлежит переданное изделие.
2. Ищет все параметры, привязанные к этому классу в CLASS_PARAMETER.
3. Создает для изделия пустые ячейки (со значениями NULL) в PRODUCT_PARAMETER.
4. Использует INSERT IGNORE для защиты от задвоения, если ячейки уже были созданы.
*/
CREATE PROCEDURE INIT_PRODUCT_PARAMS(
    IN p_id_product INT
)
BEGIN
    DECLARE v_id_class INT;
    DECLARE v_product_exists INT DEFAULT 0;

    -- проверяем существование товара и одновременно получаем его класс
    -- используем MAX(ID_CLASS), чтобы безопасно записать значение в переменную, 
    -- даже если COUNT вернет 0 (в этом случае запишется NULL)
    SELECT COUNT(*), MAX(ID_CLASS) INTO v_product_exists, v_id_class
    FROM PRODUCT
    WHERE ID_PRODUCT = p_id_product;

    IF v_product_exists = 0 THEN
        SIGNAL SQLSTATE '45000' 
        SET MESSAGE_TEXT = 'Ошибка: Указанное изделие не найдено в справочнике продукции!';
    END IF;

    -- вставка пустых ячеек
    -- берем ID параметра из шаблона класса и подставляем ID нашего нового изделия,
    -- а все колонки со значениями оставляем NULL.
    INSERT IGNORE INTO PRODUCT_PARAMETER (
        ID_PRODUCT, 
        ID_PARAM, 
        VAL_INT, 
        VAL_DOUBLE, 
        VAL_STR, 
        ID_ENUM_POS, 
        NOTE
    )
    SELECT 
        p_id_product,    -- ID нашего изделия
        ID_PARAM,        -- ID параметра (читаем из таблицы CLASS_PARAMETER)
        NULL,            -- VAL_INT (пока пустое)
        NULL,            -- VAL_DOUBLE (пока пустое)
        NULL,            -- VAL_STR (пока пустое)
        NULL,            -- ID_ENUM_POS (пока пустое)
        NULL             -- NOTE (пока пустое)
    FROM CLASS_PARAMETER
    WHERE ID_CLASS = v_id_class;

END //


/*функция: 
30. Запись и валидация конкретного значения характеристики для изделия.
вход:
  p_id_product - ID изделия
  p_id_param - ID параметра
  p_val_int - значение (если это целое число)
  p_val_double - значение (если это вещественное число)
  p_val_str - значение (если это строка)
  p_id_enum_pos - значение (если это выбор из справочника POS_ENUM)
выход:
  нет
эффекты:
1. Проверяет, была ли ячейка инициализирована (существует ли строка в PRODUCT_PARAMETER).
2. Защита от дурака: проверяет, чтобы не передали одновременно 2 разных типа значений.
3. Достает лимиты (MIN_VAL, MAX_VAL) из шаблона класса и проверяет числа на вхождение в диапазон.
4. Проверяет существование позиции перечисления, если передан p_id_enum_pos.
5. Выполняет UPDATE значений.
*/
CREATE PROCEDURE SET_PRODUCT_PARAM(
    IN p_id_product INT,
    IN p_id_param INT,
    IN p_val_int INT,
    IN p_val_double DOUBLE,
    IN p_val_str VARCHAR(150),
    IN p_id_enum_pos INT
)
BEGIN
    DECLARE v_exists INT DEFAULT 0;
    DECLARE v_id_class INT;
    DECLARE v_min_val DOUBLE;
    DECLARE v_max_val DOUBLE;
    DECLARE v_enum_exists INT DEFAULT 0;
    DECLARE v_filled_count INT DEFAULT 0;

    -- проверяем, инициализирован ли параметр
    SELECT COUNT(*) INTO v_exists
    FROM PRODUCT_PARAMETER
    WHERE ID_PRODUCT = p_id_product AND ID_PARAM = p_id_param;

    IF v_exists = 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Ошибка: Параметр не инициализирован! Сначала вызовите INIT_PRODUCT_PARAMS.';
    END IF;

    -- считаем, сколько значений передал пользователь
    -- если передано больше одного типа (например, и число 5, и строка "Красный"), блокируем операцию
    SET v_filled_count = (p_val_int IS NOT NULL) + (p_val_double IS NOT NULL) + 
                         (p_val_str IS NOT NULL) + (p_id_enum_pos IS NOT NULL);
                         
    IF v_filled_count > 1 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Ошибка: Передано несколько значений разных типов! Заполните только одно поле, остальные оставьте NULL.';
    END IF;

    -- получаем класс изделия и ограничения для этого параметра
    SELECT ID_CLASS INTO v_id_class
    FROM PRODUCT
    WHERE ID_PRODUCT = p_id_product;

    SELECT MIN_VAL, MAX_VAL INTO v_min_val, v_max_val
    FROM CLASS_PARAMETER
    WHERE ID_CLASS = v_id_class AND ID_PARAM = p_id_param;

    -- валидация: если передано вещественное число 
    IF p_val_double IS NOT NULL THEN
        IF v_min_val IS NOT NULL AND p_val_double < v_min_val THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ошибка: Значение меньше минимально допустимого!';
        END IF;
        IF v_max_val IS NOT NULL AND p_val_double > v_max_val THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ошибка: Значение больше максимально допустимого!';
        END IF;
    END IF;

    -- валидация: если передано целое число 
    IF p_val_int IS NOT NULL THEN
        IF v_min_val IS NOT NULL AND p_val_int < v_min_val THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ошибка: Значение меньше минимально допустимого!';
        END IF;
        IF v_max_val IS NOT NULL AND p_val_int > v_max_val THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ошибка: Значение больше максимально допустимого!';
        END IF;
    END IF;

    -- валидация: если передано перечисление
    IF p_id_enum_pos IS NOT NULL THEN
        SELECT COUNT(*) INTO v_enum_exists
        FROM POS_ENUM
        WHERE ID_POS = p_id_enum_pos;

        IF v_enum_exists = 0 THEN
            SIGNAL SQLSTATE '45000' 
            SET MESSAGE_TEXT = 'Ошибка: Указанное значение перечисления не найдено в справочнике POS_ENUM!';
        END IF;
    END IF;

    -- обновление строки
    -- перезаписываем все 4 колонки. 1 из них примет значение, остальные 3 станут NULL (или останутся NULL).
    UPDATE PRODUCT_PARAMETER
    SET 
        VAL_INT = p_val_int,
        VAL_DOUBLE = p_val_double,
        VAL_STR = p_val_str,
        ID_ENUM_POS = p_id_enum_pos
    WHERE ID_PRODUCT = p_id_product AND ID_PARAM = p_id_param;

END //


/*функция: 
31. Возвращает шаблон характеристик для заданного класса (какие поля нужно заполнить).
вход:
  p_id_class - ID класса из справочника PRODUCT_CLASSIFIER
выход:
  Таблица со списком параметров, их типами, лимитами и единицами измерения.
эффекты:
1. Проверяет, существует ли класс.
2. Выводит отсортированный по SORT_ORDER список характеристик.
*/
CREATE PROCEDURE GET_CLASS_PARAMS(
    IN p_id_class INT
)
BEGIN
    DECLARE v_class_exists INT DEFAULT 0;

    SELECT COUNT(*) INTO v_class_exists 
    FROM PRODUCT_CLASSIFIER 
    WHERE ID_CLASSIFIER = p_id_class;

    IF v_class_exists = 0 THEN
        SIGNAL SQLSTATE '45000' 
        SET MESSAGE_TEXT = 'Ошибка: Указанный класс изделий не найден!';
    END IF;

    SELECT 
        cp.SORT_ORDER     AS 'Порядок',
        p.ID_PARAM        AS 'ID_Параметра',
        p.SHORT_NAME      AS 'Код',
        p.NAME            AS 'Название_Характеристики',
        t.NAME            AS 'Тип_Данных',
        p.ID_TYPE         AS 'ID_Типа',
        u.SHORT_NAME      AS 'Единица_Измерения',
        cp.MIN_VAL        AS 'Мин_Значение',
        cp.MAX_VAL        AS 'Макс_Значение',
        pa.ID_AGGREGATE   AS 'ID_Родителя',            
        p_parent.NAME     AS 'Название_Родителя'       
        
    FROM CLASS_PARAMETER cp
    INNER JOIN PARAMETER p ON cp.ID_PARAM = p.ID_PARAM
    LEFT JOIN PRODUCT_CLASSIFIER t ON p.ID_TYPE = t.ID_CLASSIFIER
    LEFT JOIN UNITS_OF_MEASURE u ON p.ID_UM = u.ID_UM
    -- Новые джоины для вывода иерархии агрегатов:
    LEFT JOIN PARAMETER_AGGREGATE pa ON p.ID_PARAM = pa.ID_CHILD_PARAM
    LEFT JOIN PARAMETER p_parent ON pa.ID_AGGREGATE = p_parent.ID_PARAM
    
    WHERE cp.ID_CLASS = p_id_class
    ORDER BY cp.SORT_ORDER ASC;
END //


/*функция: 
32. Вывод заполненных характеристик конкретного изделия.
вход:
  p_id_product - ID товара из справочника PRODUCT
выход:
  Таблица со списком характеристик, их объединенными значениями и единицами измерения.
эффекты:
1. Проверяет существование товара и определяет его класс.
2. Объединяет данные из 5 разных таблиц (Параметры, Значения, Единицы измерения, Шаблон класса, Перечисления).
3. Записивает 4 колонки значений в одну текстовую строку.
*/
CREATE PROCEDURE GET_PRODUCT_PARAMS(
    IN p_id_product INT
)
BEGIN
    DECLARE v_exists INT DEFAULT 0;
    DECLARE v_id_class INT;

    -- 1проверяем существование товара и узнаем его класс 
    -- класс нужен, чтобы правильно отсортировать характеристики по SORT_ORDER
    SELECT COUNT(*), MAX(ID_CLASS) INTO v_exists, v_id_class
    FROM PRODUCT
    WHERE ID_PRODUCT = p_id_product;

    IF v_exists = 0 THEN
        SIGNAL SQLSTATE '45000' 
        SET MESSAGE_TEXT = 'Ошибка: Указанное изделие не найдено!';
    END IF;

    -- основной запрос на создание строки
    SELECT 
        cp.SORT_ORDER	  AS 'Порядок',
        p.NAME			  AS 'Характеристика',
        
        -- берем первое непустое значение из 4 вариантов.
        -- CAST нужен, чтобы превратить числа в текст для конкатенации в единую колонку вывода.
        COALESCE(
            CAST(pp.VAL_INT AS CHAR),
            CAST(pp.VAL_DOUBLE AS CHAR),
            pp.VAL_STR,
            e.NAME,           -- если это ссылка на перечисление, выводим сразу текст позиции (например, "AM5")
            'Не указано'      -- если везде NULL
        )                 AS 'Значение',
        
        -- выводим единицу измерения (если ее нет, выводим пустую строку, а не слово NULL)
        IFNULL(u.SHORT_NAME, '') AS 'Единица_Измерения',
        
        pp.NOTE           AS 'Примечание'
        
    FROM PRODUCT_PARAMETER pp
    
    -- добавляем глобальное имя параметра (например, "Базовая частота")
    INNER JOIN PARAMETER p ON pp.ID_PARAM = p.ID_PARAM
    
    -- добавляем шаблон класса, чтобы получить правильный порядок вывода
    INNER JOIN CLASS_PARAMETER cp ON cp.ID_CLASS = v_id_class AND cp.ID_PARAM = p.ID_PARAM
    
    -- добавляем единицы измерения
    LEFT JOIN UNITS_OF_MEASURE u ON p.ID_UM = u.ID_UM
    
    -- добавляем справочник перечислений 
    LEFT JOIN POS_ENUM e ON pp.ID_ENUM_POS = e.ID_POS
    
    WHERE pp.ID_PRODUCT = p_id_product
    ORDER BY cp.SORT_ORDER ASC;

END //

/*функция: 
33. Поиск изделий внутри класса по заданному диапазону числового параметра.
вход:
  p_id_class - ID класса из справочника PRODUCT_CLASSIFIER
  p_id_param - ID параметра из справочника PARAMETER
  p_min_val  - Нижняя граница поиска (включительно)
  p_max_val  - Верхняя граница поиска (включительно)
выход:
  Таблица со списком подходящих товаров и их значениями.
эффекты:
1. Проверяет существование класса.
2. Ищет товары, у которых значение (целое или вещественное) попадает в диапазон [p_min_val; p_max_val].
*/
CREATE PROCEDURE FIND_PRODUCTS_BY_PARAM(
    IN p_id_class INT,
    IN p_id_param INT,
    IN p_min_val DOUBLE,
    IN p_max_val DOUBLE
)
BEGIN
    DECLARE v_class_exists INT DEFAULT 0;

    -- проверяем существование класса
    SELECT COUNT(*) INTO v_class_exists 
    FROM PRODUCT_CLASSIFIER 
    WHERE ID_CLASSIFIER = p_id_class;

    IF v_class_exists = 0 THEN
        SIGNAL SQLSTATE '45000' 
        SET MESSAGE_TEXT = 'Ошибка: Указанный класс изделий не найден!';
    END IF;

    -- защита от неправильных границ диапазона
    IF p_min_val > p_max_val THEN
        SIGNAL SQLSTATE '45000' 
        SET MESSAGE_TEXT = 'Ошибка: Нижняя граница поиска не может быть больше верхней!';
    END IF;

    -- выполнение поиска
    SELECT 
        prod.ID_PRODUCT AS 'ID_Товара',
        prod.ARTICLE    AS 'Артикул',
        prod.NAME       AS 'Наименование',
        p.NAME          AS 'Характеристика',
        
        -- берём то число, которое заполнено (Double или Int)
        COALESCE(pp.VAL_DOUBLE, pp.VAL_INT) AS 'Значение',
        
        IFNULL(u.SHORT_NAME, '') AS 'ЕИ'
        
    FROM PRODUCT prod
    
    -- добавляем значения параметров
    INNER JOIN PRODUCT_PARAMETER pp ON prod.ID_PRODUCT = pp.ID_PRODUCT
    
    -- добавляем справочник параметров для получения имени характеристики
    INNER JOIN PARAMETER p ON pp.ID_PARAM = p.ID_PARAM
    
    -- добавляем единицы измерения
    LEFT JOIN UNITS_OF_MEASURE u ON p.ID_UM = u.ID_UM
    
    WHERE prod.ID_CLASS = p_id_class 
      AND pp.ID_PARAM = p_id_param
      -- фильтруем только те записи, где числовое значение попадает в заданный диапазон
      AND COALESCE(pp.VAL_DOUBLE, pp.VAL_INT) BETWEEN p_min_val AND p_max_val
      
    ORDER BY COALESCE(pp.VAL_DOUBLE, pp.VAL_INT) ASC;

END //


/*функция: 
34. Добавление параметра-компонента в состав параметра-агрегата.
вход:
  p_id_aggregate - ID родительского параметра (сам агрегат, например "Габариты")
  p_id_child - ID дочернего параметра (компонент, например "Ширина")
выход:
  нет
эффекты:
1. Защищает от вкладывания параметра самого в себя.
2. Проверяет существование обоих параметров в справочнике PARAMETER.
3. Автоматически высчитывает следующий порядковый номер (SORT_ORDER) внутри агрегата.
4. Выдает ошибку, если такой компонент уже добавлен в этот агрегат.
*/
CREATE PROCEDURE ADD_AGGREGATE_COMPONENT(
    IN p_id_aggregate INT,
    IN p_id_child INT
)
BEGIN
    DECLARE v_agg_exists INT DEFAULT 0;
    DECLARE v_child_exists INT DEFAULT 0;
    DECLARE v_next_sort_order INT DEFAULT 1;

    -- обработчик ошибки 1062 (нарушение уникальности составного ключа)
    DECLARE EXIT HANDLER FOR 1062
    BEGIN
        SIGNAL SQLSTATE '45000' 
        SET MESSAGE_TEXT = 'Ошибка: Этот параметр-компонент уже добавлен в состав данного агрегата!';
    END;

    -- параметр не может включать сам себя
    IF p_id_aggregate = p_id_child THEN
        SIGNAL SQLSTATE '45000' 
        SET MESSAGE_TEXT = 'Ошибка: Параметр не может быть компонентом самого себя!';
    END IF;

    -- проверка существования агрегата
    SELECT COUNT(*) INTO v_agg_exists 
    FROM PARAMETER 
    WHERE ID_PARAM = p_id_aggregate;

    IF v_agg_exists = 0 THEN
        SIGNAL SQLSTATE '45000' 
        SET MESSAGE_TEXT = 'Ошибка: Родительский параметр не найден в базе!';
    END IF;

    -- проверка существования компонента
    SELECT COUNT(*) INTO v_child_exists 
    FROM PARAMETER 
    WHERE ID_PARAM = p_id_child;

    IF v_child_exists = 0 THEN
        SIGNAL SQLSTATE '45000' 
        SET MESSAGE_TEXT = 'Ошибка: Добавляемый параметр не найден в базе!';
    END IF;

    -- автоматическое вычисление следующего порядкового номера
    SELECT COALESCE(MAX(SORT_ORDER), 0) + 1 INTO v_next_sort_order
    FROM PARAMETER_AGGREGATE
    WHERE ID_AGGREGATE = p_id_aggregate;

    -- запись в таблицу состава
    INSERT INTO PARAMETER_AGGREGATE (ID_AGGREGATE, ID_CHILD_PARAM, SORT_ORDER)
    VALUES (p_id_aggregate, p_id_child, v_next_sort_order);

END //


/*функция: 
35. Удаление параметра-компонента из состава агрегата.
вход:
  p_id_aggregate - ID родительского параметра 
  p_id_child - ID дочернего параметра, который нужно исключить
выход:
  нет
эффекты:
1. Проверяет, существует ли вообще такая связь (вложен ли этот компонент в этот агрегат).
2. Физически удаляет строку-связку из таблицы PARAMETER_AGGREGATE.
3. Сами параметры (ID_AGGREGATE и ID_CHILD_PARAM) остаются в таблице PARAMETER нетронутыми.
*/
CREATE PROCEDURE DEL_AGGREGATE_COMPONENT(
    IN p_id_aggregate INT,
    IN p_id_child INT
)
BEGIN
    DECLARE v_link_exists INT DEFAULT 0;

    -- проверяем, существует ли такая связь в базе
    SELECT COUNT(*) INTO v_link_exists
    FROM PARAMETER_AGGREGATE
    WHERE ID_AGGREGATE = p_id_aggregate AND ID_CHILD_PARAM = p_id_child;

    IF v_link_exists = 0 THEN
        SIGNAL SQLSTATE '45000' 
        SET MESSAGE_TEXT = 'Ошибка: Данный компонент не найден в составе указанного агрегата!';
    END IF;

    -- удаление только самой связи
    DELETE FROM PARAMETER_AGGREGATE
    WHERE ID_AGGREGATE = p_id_aggregate AND ID_CHILD_PARAM = p_id_child;

END //


/*функция: 
36. Возвращает полный список параметров, входящих в состав запрошенного агрегата.
вход:
  p_id_aggregate - ID родительского параметра
выход:
  Таблица со списком компонентов, отсортированная по порядку вывода.
эффекты:
1. Проверяет существование запрашиваемого агрегата.
2. Извлекает и расшифровывает состав агрегата (получает тип данных, единицу измерения и т.д.).
*/
CREATE PROCEDURE GET_AGGREGATE_COMPONENTS(
    IN p_id_aggregate INT
)
BEGIN
    DECLARE v_agg_exists INT DEFAULT 0;

    -- проверяем, существует ли такой параметр
    SELECT COUNT(*) INTO v_agg_exists 
    FROM PARAMETER 
    WHERE ID_PARAM = p_id_aggregate;

    IF v_agg_exists = 0 THEN
        SIGNAL SQLSTATE '45000' 
        SET MESSAGE_TEXT = 'Ошибка: Указанный параметр-агрегат не найден в справочнике!';
    END IF;

    -- извлекаем и расшифровываем состав агрегата
    SELECT 
        pa.SORT_ORDER     AS 'Порядок',
        p.ID_PARAM        AS 'ID_Компонента',
        p.SHORT_NAME      AS 'Код',
        p.NAME            AS 'Название_Компонента',
        
        -- добавляем название типа данных (или справочника)
        t.NAME            AS 'Тип_Данных',
        p.ID_TYPE         AS 'ID_Типа',
        
        -- добавляем единицу измерения (если есть, иначе пустота)
        IFNULL(u.SHORT_NAME, '') AS 'Единица_Измерения'
        
    FROM PARAMETER_AGGREGATE pa
    
    -- соединяем со справочником параметров, чтобы получить имена компонентов
    INNER JOIN PARAMETER p ON pa.ID_CHILD_PARAM = p.ID_PARAM
    
    -- соединяем с классификатором для получения имени типа (число, строка, перечисление)
    LEFT JOIN PRODUCT_CLASSIFIER t ON p.ID_TYPE = t.ID_CLASSIFIER
    
    -- соединяем с единицами измерения (например, "мм" или "кг")
    LEFT JOIN UNITS_OF_MEASURE u ON p.ID_UM = u.ID_UM
    
    WHERE pa.ID_AGGREGATE = p_id_aggregate
    ORDER BY pa.SORT_ORDER ASC;

END //


/*функция: 
37. Поиск изделий внутри класса по строковому значению параметра.
вход:
  p_id_class - ID класса из справочника PRODUCT_CLASSIFIER
  p_id_param - ID параметра из справочника PARAMETER
  p_search_str - Строка для поиска (например, 'Красный')
выход:
  Таблица со списком подходящих товаров.
*/
CREATE PROCEDURE FIND_PRODUCTS_BY_STR_PARAM(
    IN p_id_class INT,
    IN p_id_param INT,
    IN p_search_str VARCHAR(150)
)
BEGIN
    DECLARE v_class_exists INT DEFAULT 0;

    -- проверяем существование класса
    SELECT COUNT(*) INTO v_class_exists 
    FROM PRODUCT_CLASSIFIER 
    WHERE ID_CLASSIFIER = p_id_class;

    IF v_class_exists = 0 THEN
        SIGNAL SQLSTATE '45000' 
        SET MESSAGE_TEXT = 'Ошибка: Указанный класс изделий не найден!';
    END IF;

    -- выполнение поиска
    SELECT 
        prod.ID_PRODUCT AS 'ID_Товара',
        prod.ARTICLE    AS 'Артикул',
        prod.NAME       AS 'Наименование',
        p.NAME          AS 'Характеристика',
        pp.VAL_STR      AS 'Значение'
    FROM PRODUCT prod
    
    INNER JOIN PRODUCT_PARAMETER pp ON prod.ID_PRODUCT = pp.ID_PRODUCT
    INNER JOIN PARAMETER p ON pp.ID_PARAM = p.ID_PARAM
    
    WHERE prod.ID_CLASS = p_id_class 
      AND pp.ID_PARAM = p_id_param
      AND pp.VAL_STR LIKE CONCAT('%', p_search_str, '%')
      
    ORDER BY prod.NAME ASC;

END //

/*функция: 
38. Поиск изделий внутри класса по значению из справочника перечислений (POS_ENUM).
вход:
  p_id_class - ID класса из справочника PRODUCT_CLASSIFIER
  p_id_param - ID параметра из справочника PARAMETER
  p_id_enum_pos - ID конкретной позиции из справочника POS_ENUM
выход:
  Таблица со списком подходящих товаров.
*/
CREATE PROCEDURE FIND_PRODUCTS_BY_ENUM_PARAM(
    IN p_id_class INT,
    IN p_id_param INT,
    IN p_id_enum_pos INT
)
BEGIN
    DECLARE v_class_exists INT DEFAULT 0;

    -- проверяем существование класса
    SELECT COUNT(*) INTO v_class_exists 
    FROM PRODUCT_CLASSIFIER 
    WHERE ID_CLASSIFIER = p_id_class;

    IF v_class_exists = 0 THEN
        SIGNAL SQLSTATE '45000' 
        SET MESSAGE_TEXT = 'Ошибка: Указанный класс изделий не найден!';
    END IF;

    -- выполнение поиска
    SELECT 
        prod.ID_PRODUCT AS 'ID_Товара',
        prod.ARTICLE    AS 'Артикул',
        prod.NAME       AS 'Наименование',
        p.NAME          AS 'Характеристика',
        
        -- получаем текстовое название позиции из справочника для красивого вывода
        e.NAME          AS 'Значение'
    FROM PRODUCT prod
    
    INNER JOIN PRODUCT_PARAMETER pp ON prod.ID_PRODUCT = pp.ID_PRODUCT
    INNER JOIN PARAMETER p ON pp.ID_PARAM = p.ID_PARAM
    
    -- Обязательно добавляем POS_ENUM, чтобы превратить ID_ENUM_POS в читаемый текст
    INNER JOIN POS_ENUM e ON pp.ID_ENUM_POS = e.ID_POS
    
    WHERE prod.ID_CLASS = p_id_class 
      AND pp.ID_PARAM = p_id_param
      -- строгое сравнение по ID позиции
      AND pp.ID_ENUM_POS = p_id_enum_pos
      
    ORDER BY prod.NAME ASC;

END //

/*функция: 
39. Вывод всех изделий заданного класса с их характеристиками.
вход:
  p_id_class - ID класса из справочника PRODUCT_CLASSIFIER
выход:
  Таблица со списком товаров, где все параметры собраны в одну колонку "Характеристики".
эффекты:
1. Проверяет существование класса.
2. Группирует данные по ID товара.
3. Склеивает параметры (Имя: Значение ЕИ) с помощью GROUP_CONCAT.
*/
CREATE PROCEDURE GET_CLASS_PRODUCTS_WITH_PARAMS(
    IN p_id_class INT
)
BEGIN
    DECLARE v_class_exists INT DEFAULT 0;
	DECLARE v_has_children INT DEFAULT 0;
    
    -- проверяем существование класса
    SELECT COUNT(*) INTO v_class_exists 
    FROM PRODUCT_CLASSIFIER 
    WHERE ID_CLASSIFIER = p_id_class;

    IF v_class_exists = 0 THEN
        SIGNAL SQLSTATE '45000' 
        SET MESSAGE_TEXT = 'Ошибка: Указанный класс изделий не найден!';
    END IF;
    
    -- проверяем терминальность класса
    -- ищем, есть ли в классификаторе папки, чьим родителем является запрошенный класс
    SELECT COUNT(*) INTO v_has_children
    FROM PRODUCT_CLASSIFIER
    WHERE MAIN_CLASSIFIER = p_id_class; 

    IF v_has_children > 0 THEN
        SIGNAL SQLSTATE '45000' 
        SET MESSAGE_TEXT = 'Ошибка: Класс не является терминальным (содержит вложенные папки)! Вывод товаров разрешен только для конечных категорий.';
    END IF;

    -- основной запрос
    SELECT 
        prod.ID_PRODUCT AS 'ID_Товара',
        prod.ARTICLE    AS 'Артикул',
        prod.NAME       AS 'Наименование',
        
        -- склеиваем название параметра, его значение и единицу измерения в одну строку.
        -- затем все эти строки для одного товара склеиваем через разделитель " | ".
        GROUP_CONCAT(
            CONCAT(
                p.NAME, ': ', 
                COALESCE(
                    CAST(pp.VAL_INT AS CHAR),
                    CAST(pp.VAL_DOUBLE AS CHAR),
                    pp.VAL_STR,
                    e.NAME,
                    'Не указано'
                ),
                IFNULL(CONCAT(' ', u.SHORT_NAME), '') -- добавляем пробел перед ЕИ, если она есть
            )
            ORDER BY cp.SORT_ORDER ASC -- сортируем параметры внутри склейки по задуманному порядку
            SEPARATOR ' | '
        ) AS 'Характеристики'
        
    FROM PRODUCT prod
    
    -- добавляем значения параметров
    INNER JOIN PRODUCT_PARAMETER pp ON prod.ID_PRODUCT = pp.ID_PRODUCT
    
    -- добавляем имена параметров
    INNER JOIN PARAMETER p ON pp.ID_PARAM = p.ID_PARAM
    
    -- добавляем шаблон класса (нужен для сортировки параметров внутри GROUP_CONCAT)
    INNER JOIN CLASS_PARAMETER cp ON prod.ID_CLASS = cp.ID_CLASS AND pp.ID_PARAM = cp.ID_PARAM
    
    -- добавляем единицы измерения
    LEFT JOIN UNITS_OF_MEASURE u ON p.ID_UM = u.ID_UM
    
    -- добавляем справочник перечислений
    LEFT JOIN POS_ENUM e ON pp.ID_ENUM_POS = e.ID_POS
    
    WHERE prod.ID_CLASS = p_id_class
    
    -- группируем результат по самому товару, чтобы он вывелся одной строкой
    GROUP BY 
        prod.ID_PRODUCT, 
        prod.ARTICLE, 
        prod.NAME
        
    ORDER BY prod.NAME ASC;

END //

/*функция: 
40. Привязка параметра к классу с автоматической инициализацией пустых значений для всех товаров этого класса.
вход:
  p_id_class - ID класса из PRODUCT_CLASSIFIER
  p_id_param - ID параметра из глобального справочника PARAMETER
  p_min_val - Минимальное допустимое значение (NULL, если нет)
  p_max_val - Максимальное допустимое значение (NULL, если нет)
выход:
  нет
эффекты:
1. Проверяет терминальность класса.
2. Привязывает параметр к шаблону класса.
3. Создает пустые ячейки (со значениями NULL) для этого параметра у всех уже существующих в классе изделий.
*/
CREATE PROCEDURE BIND_AND_INIT_PARAM_TO_CLASS(
    IN p_id_class INT,
    IN p_id_param INT,
    IN p_min_val DOUBLE,
    IN p_max_val DOUBLE
)
BEGIN
	DECLARE v_has_children INT DEFAULT 0;
    
    -- проверяем терминальность класса
    SELECT COUNT(*) INTO v_has_children 
    FROM PRODUCT_CLASSIFIER 
    WHERE MAIN_CLASSIFIER = p_id_class;

    IF v_has_children > 0 THEN
        SIGNAL SQLSTATE '45000' 
        SET MESSAGE_TEXT = 'Ошибка: Характеристики можно привязывать только к терминальным классам (у которых нет подкатегорий)!';
    END IF;
    
    -- вызываем процедуру привязки параметра к классу 
    CALL BIND_PARAM_TO_CLASS(p_id_class, p_id_param, p_min_val, p_max_val);

    -- массово инициализируем пустые ячейки для всех уже существующих товаров этого класса
    INSERT IGNORE INTO PRODUCT_PARAMETER (
        ID_PRODUCT, 
        ID_PARAM, 
        VAL_INT, 
        VAL_DOUBLE, 
        VAL_STR, 
        ID_ENUM_POS, 
        NOTE
    )
    SELECT 
        ID_PRODUCT,      -- берем ID каждого товара из этого класса
        p_id_param,      -- ID нового параметра
        NULL, NULL, NULL, NULL, NULL -- пустые значения
    FROM PRODUCT
    WHERE ID_CLASS = p_id_class;

END //


-- НОВЫЕ ФУНКЦИИ
/*функция: 
41. Удаление параметра из глобального справочника PARAMETER.
вход:
  p_id_param - ID удаляемого параметра
выход:
  нет
эффекты:
1. Удаляет запись из PARAMETER.
2. Выдает ошибку, если параметр привязан к классам, товарам или агрегатам.
*/
CREATE PROCEDURE DEL_PARAMETER(
    IN p_id_param INT
)
BEGIN
    DECLARE v_class_count INT DEFAULT 0;
    DECLARE v_product_count INT DEFAULT 0;
    DECLARE v_agg_count INT DEFAULT 0;

    -- проверка привязки к параметрам классов (CLASS_PARAMETER)
    SELECT COUNT(*) INTO v_class_count 
    FROM CLASS_PARAMETER 
    WHERE ID_PARAM = p_id_param;

    -- проверка привязки к конкретным изделиям (PRODUCT_PARAMETER)
    SELECT COUNT(*) INTO v_product_count 
    FROM PRODUCT_PARAMETER 
    WHERE ID_PARAM = p_id_param;

    -- проверка использования в агрегатах
    SELECT COUNT(*) INTO v_agg_count 
    FROM PARAMETER_AGGREGATE 
    WHERE ID_AGGREGATE = p_id_param OR ID_CHILD_PARAM = p_id_param;

    IF v_class_count > 0 OR v_product_count > 0 OR v_agg_count > 0 THEN
        SIGNAL SQLSTATE '45000' 
        SET MESSAGE_TEXT = 'Ошибка: Нельзя удалить параметр! Он используется в шаблонах классов, заполнен у товаров или является частью агрегата.';
    ELSE
        DELETE FROM PARAMETER 
        WHERE ID_PARAM = p_id_param;
    END IF;
END //


/*функция: 
42. Удаление привязки параметра к классу только для пустых классов.
вход:
  p_id_class - ID класса
  p_id_param - ID отвязываемого параметра
выход:
  нет
эффекты:
1. Удаляет запись из CLASS_PARAMETER.
2. Блокирует удаление, если в классе есть товары.
*/
CREATE PROCEDURE DEL_CLASS_PARAM_SAFE(
    IN p_id_class INT,
    IN p_id_param INT
)
BEGIN
    DECLARE v_product_count INT DEFAULT 0;

    -- проверяем наличие изделий в классе
    SELECT COUNT(*) INTO v_product_count 
    FROM PRODUCT 
    WHERE ID_CLASS = p_id_class;

    IF v_product_count > 0 THEN
        SIGNAL SQLSTATE '45000' 
        SET MESSAGE_TEXT = 'Ошибка: Нельзя безопасно удалить характеристику из класса, в котором уже есть изделия!';
    ELSE
        -- удаляем связь параметра с классом
        DELETE FROM CLASS_PARAMETER 
        WHERE ID_CLASS = p_id_class AND ID_PARAM = p_id_param;
    END IF;
END //

/*функция: 
43. Удаление параметра из класса с автоматическим удалением значений у всех товаров этого класса.
вход:
  p_id_class - ID класса
  p_id_param - ID отвязываемого параметра
выход:
  нет
эффекты:
1. Физически удаляет значения этого параметра (PRODUCT_PARAMETER) у всех товаров внутри этого класса.
2. Удаляет параметр из шаблона класса (CLASS_PARAMETER).
*/
CREATE PROCEDURE DEL_CLASS_PARAM_CASCADE(
    IN p_id_class INT,
    IN p_id_param INT
)
BEGIN
    -- сначала удаляем значения этого параметра у всех изделий, 
    -- которые лежат в классе.
    DELETE FROM PRODUCT_PARAMETER 
    WHERE ID_PARAM = p_id_param 
      AND ID_PRODUCT IN (
          SELECT ID_PRODUCT FROM PRODUCT WHERE ID_CLASS = p_id_class
      );

    -- затем удаляем саму привязку из шаблона класса
    DELETE FROM CLASS_PARAMETER 
    WHERE ID_CLASS = p_id_class AND ID_PARAM = p_id_param;
END //


/*функция: 
44. Изменение порядка вывода параметров.
вход:
  p_id_class - ID класса
  p_id_param_1 - ID первого параметра
  p_id_param_2 - ID второго параметра
выход:
  нет
эффекты:
1. Меняет значения SORT_ORDER местами.
2. Блокирует обмен, если элементы находятся на разных уровнях иерархии или в разных агрегатах.
3. Автоматически пересчитывает все порядковые номера в классе, чтобы "дети" перемещались вслед за "родителем".
*/
CREATE PROCEDURE SWAP_CLASS_PARAM_SORT(
    IN p_id_class INT,
    IN p_id_param_1 INT,
    IN p_id_param_2 INT
)
BEGIN
    DECLARE v_sort_1 INT;
    DECLARE v_sort_2 INT;
    
    -- переменные для хранения ID родителя, если параметр является агрегатом
    DECLARE v_parent_1 INT DEFAULT NULL;
    DECLARE v_parent_2 INT DEFAULT NULL;

    -- получаем порядок первого параметра
    SELECT SORT_ORDER INTO v_sort_1 
    FROM CLASS_PARAMETER 
    WHERE ID_CLASS = p_id_class AND ID_PARAM = p_id_param_1;

    -- получаем порядок второго параметра
    SELECT SORT_ORDER INTO v_sort_2 
    FROM CLASS_PARAMETER 
    WHERE ID_CLASS = p_id_class AND ID_PARAM = p_id_param_2;

    -- проверка существования привязок
    IF v_sort_1 IS NULL OR v_sort_2 IS NULL THEN
        SIGNAL SQLSTATE '45000' 
        SET MESSAGE_TEXT = 'Ошибка: Один или оба параметра не привязаны к указанному классу!';
    END IF;

    -- ищем являются ли параметры детьми какого-либо агрегата
    SELECT ID_AGGREGATE INTO v_parent_1 
    FROM PARAMETER_AGGREGATE 
    WHERE ID_CHILD_PARAM = p_id_param_1 LIMIT 1;

    SELECT ID_AGGREGATE INTO v_parent_2 
    FROM PARAMETER_AGGREGATE 
    WHERE ID_CHILD_PARAM = p_id_param_2 LIMIT 1;

    -- оператор <=> безопасно сравнивает NULL значения
    IF NOT (v_parent_1 <=> v_parent_2) THEN
        SIGNAL SQLSTATE '45000' 
        SET MESSAGE_TEXT = 'Ошибка: Компоненты агрегата могут менять порядок только между собой внутри своего родителя.';
    END IF;

    -- выполняем обмен значениями 
    UPDATE CLASS_PARAMETER 
    SET SORT_ORDER = -1 
    WHERE ID_CLASS = p_id_class AND ID_PARAM = p_id_param_1;

    UPDATE CLASS_PARAMETER 
    SET SORT_ORDER = v_sort_1 
    WHERE ID_CLASS = p_id_class AND ID_PARAM = p_id_param_2;

    UPDATE CLASS_PARAMETER 
    SET SORT_ORDER = v_sort_2 
    WHERE ID_CLASS = p_id_class AND ID_PARAM = p_id_param_1;

    -- если переместился родитель - его новый номер становится якорем и дети сдвигаются к нему.
    UPDATE CLASS_PARAMETER cp
    JOIN (
        SELECT 
            cp_inner.ID_PARAM,
            -- генерируем новые последовательные номера (1, 2, 3...) 
            ROW_NUMBER() OVER (
                ORDER BY 
                    -- обычная сортировка - группируемся по номеру родителя.
                    -- если у параметра нет родителя, он сортируется по своему собственному номеру.
                    COALESCE(parent_cp.SORT_ORDER, cp_inner.SORT_ORDER) ASC,
                    
                    -- сортировка внутри группы
                    -- сам родитель получает 0, а его дети выстраиваются за ним.
                    (CASE WHEN pa.ID_AGGREGATE IS NOT NULL THEN cp_inner.SORT_ORDER ELSE 0 END) ASC
            ) AS new_sort
        FROM CLASS_PARAMETER cp_inner
        LEFT JOIN PARAMETER_AGGREGATE pa ON cp_inner.ID_PARAM = pa.ID_CHILD_PARAM
        LEFT JOIN CLASS_PARAMETER parent_cp ON pa.ID_AGGREGATE = parent_cp.ID_PARAM AND parent_cp.ID_CLASS = p_id_class
        WHERE cp_inner.ID_CLASS = p_id_class
    ) sorted ON cp.ID_PARAM = sorted.ID_PARAM
    -- присваиваем новые порядковые номера
    SET cp.SORT_ORDER = sorted.new_sort
    WHERE cp.ID_CLASS = p_id_class;

END //

/*функция: 
Вывод списка всех классов, к которым привязан хотя бы один параметр.
*/
CREATE PROCEDURE GET_CLASSES_WITH_PARAMS()
BEGIN
    SELECT 
        c.ID_CLASSIFIER, 
        c.SHORT_NAME, 
        c.NAME,
        COUNT(cp.ID_PARAM) AS PARAM_COUNT
    FROM PRODUCT_CLASSIFIER c
    -- INNER JOIN оставит только те классы, которые есть в таблице связей CLASS_PARAMETER
    INNER JOIN CLASS_PARAMETER cp ON c.ID_CLASSIFIER = cp.ID_CLASS
    GROUP BY 
        c.ID_CLASSIFIER, 
        c.SHORT_NAME, 
        c.NAME
    ORDER BY 
        c.NAME ASC;
END //

DELIMITER ;


-- очистка таблиц 
SET FOREIGN_KEY_CHECKS = 0;
TRUNCATE TABLE PRODUCT;
TRUNCATE TABLE PRODUCT_CLASSIFIER;
TRUNCATE TABLE UNITS_OF_MEASURE;
SET FOREIGN_KEY_CHECKS = 1;

-- создание единиц измерения 
-- создаем базовые единицы 
CALL ADD_UM('796', 'шт', 'Штука', NULL, 1.0);       --  ID 1
CALL ADD_UM('166', 'кг', 'Килограмм', NULL, 1.0);   --  ID 2

-- создаем производные единицы
-- упаковка на 10 штук ссылается на "шт" (ID 1) с множителем 10
CALL ADD_UM('778', 'упак 10шт', 'Упаковка', 1, 10.0); --  ID 3

-- ссылается на "кг" (ID 2) с множителем 1000
CALL ADD_UM('168', 'т', 'Тонна', 2, 1000.0);          --  ID 4

-- создание дерева классов
-- корневой кдасс (MAIN_CLASSIFIER = NULL)
CALL ADD_CLASS(NULL, 1, 'ROOT', 'Классификатор');        
SET @class_root = LAST_INSERT_ID();

CALL ADD_CLASS(@class_root, 1, 'PROD', 'Изделия');         
SET @class_product = LAST_INSERT_ID();

CALL ADD_CLASS(@class_product, 1, 'CPU', 'Процессоры AMD');          
SET @class_CPU = LAST_INSERT_ID();
CALL ADD_CLASS(@class_product, 1, 'GPU', 'Видеокарты Radeon');   
SET @class_GPU = LAST_INSERT_ID();    
CALL ADD_CLASS(@class_product, 1, 'TEST', 'Временный класс');    
SET @class_delete_test = LAST_INSERT_ID(); 

-- подклассы для процессоров (ID 2)
CALL ADD_CLASS(@class_CPU, 1, 'CPU_DESK', 'Десктопные процессоры'); 
SET @class_CPU_DESK = LAST_INSERT_ID(); 
CALL ADD_CLASS(@class_CPU, 1, 'CPU_SERV', 'Серверные процессоры'); 
SET @class_CPU_SERV = LAST_INSERT_ID(); 

-- подклассы для видеокарт (ID 3)
CALL ADD_CLASS(@class_GPU, 1, 'GPU_GAME', 'Игровые видеокарты');   
SET @class_GPU_GAME = LAST_INSERT_ID(); 
CALL ADD_CLASS(@class_GPU, 1, 'GPU_PRO', 'Профессиональные ВК');    -- ID 8
SET @class_GPU_PRO = LAST_INSERT_ID(); 

-- создание изделий
-- в десктопные процессоры (ID 5)
CALL ADD_PRODUCT(@class_CPU_DESK, 1, 'AMD Ryzen 5 7600X', 'R57600'); -- ID_P 1
CALL ADD_PRODUCT(@class_CPU_DESK, NULL, 'AMD Ryzen 7 7800X3D', 'R77800'); -- ID_P 2
CALL ADD_PRODUCT(@class_CPU_DESK, 1, 'AMD Ryzen 9 7950X', 'R97950'); -- ID_P 3

SELECT * FROM PRODUCT;
CALL GET_PRODUCTS_BY_CLASS(@class_CPU_DESK);

--  в серверные процессоры (ID 6)
CALL ADD_PRODUCT(@class_CPU_SERV, 1, 'AMD EPYC 9654', 'E9654'); -- ID_P 4
CALL ADD_PRODUCT(@class_CPU_SERV, 1, 'AMD EPYC 9754', 'E9754'); -- ID_P 5

-- в игровые видеокарты (ID 7)
CALL ADD_PRODUCT(@class_GPU_GAME, 1, 'Radeon RX 7600', 'RX7600'); -- ID_P 6
CALL ADD_PRODUCT(@class_GPU_GAME, 1, 'Radeon RX 7800 XT', 'RX7800'); -- ID_P 7
CALL ADD_PRODUCT(@class_GPU_GAME, 1, 'Radeon RX 7900 XTX', 'RX7900'); -- ID_P 8

-- в профессиональные видеокарты (ID 8)
CALL ADD_PRODUCT(@class_GPU_PRO, 1, 'Radeon Pro W7800', 'W7800'); -- ID_P 9
CALL ADD_PRODUCT(@class_GPU_PRO, 1, 'Radeon Pro W7900', 'W7900'); -- ID_P 10

-- Для тестирования работы 3 снимать комментарии с этого блока не нужно
/*
-- проверим таблицы
SELECT * FROM UNITS_OF_MEASURE; 
SELECT * FROM PRODUCT_CLASSIFIER;
SELECT * FROM PRODUCT;

-- 1 вывод полного дерева 
CALL GET_FULL_TREE(1);

-- 2 поиск терминальных классов  (в какие классы внутри процессоров можно класть товар)
CALL GET_TERMINAL_CLASSES(2);

-- 3 получение всех товаров ветки (достанем все процессоры)
CALL GET_PRODUCTS_BY_CLASS(2);

-- 4 путь наверх от класса (для серверных процессоров)
CALL GET_CLASS_PARENTS(6);

-- 5 путь наверх от товара (от Ryzen 5)
CALL GET_PRODUCT_PARENTS(1);

-- 6 меняем порядок вывода (Десктопные (ID 5) и Серверные (ID 6) меняем местами)
CALL SWAP_SORT_ORDER(5, 6);
-- смотрим изменения
CALL GET_FULL_TREE(1);

-- 7 перенос товара в другой класс (перенесем Ryzen 5 (ID 1) в серверные (ID 6))
CALL MOVE_PRODUCT(1, 6);
-- смотрим изменения
CALL GET_PRODUCTS_BY_CLASS(6);

-- 8 безопасное удаление пустого класса (удаляем ID 4)
CALL DEL_CLASS(4);
-- смотрим изменения
CALL GET_FULL_TREE(1);

-- 9 безопасное удаление товара (удалим EPYC 9754 (ID 5))
CALL DEL_PRODUCT(5);
-- смотрим изменения
CALL GET_PRODUCTS_BY_CLASS(6);

-- 10 проверка на циклы (таблица должна вернуться пустой)
CALL DIAGNOSE_CYCLES();

-- 11 вывод правил преобразования единиц измерения
SELECT GET_UM_CONVERSION(4);

-- 12 удаление промежуточного класса с сохранением подклассов
-- для наглядности создадим временную ветку
CALL ADD_CLASS(1, 1, 'DEL_TEST', 'Ветка для тестов удаления');     --  ID 9
CALL ADD_CLASS(9, 1, 'INTER_FLD', 'Промежуточный класс');          --  ID 10
CALL ADD_CLASS(10, 1, 'LEAF_FLD', 'Вложенный класс');              --  ID 11

CALL GET_FULL_TREE(9);

-- 13 удаляем промежуточный узел (ID 10).
CALL DEL_CLASS(10);
CALL GET_FULL_TREE(9);

-- 14 каскадное удаление ветки
CALL CASCADE_DELETE_CLASS(9);
CALL GET_FULL_TREE(1);

CALL GET_FULL_TREE(3);
-- 15. разделение класса на 2 потомка 
CALL SPLIT_CLASS(
    3, 
    NULL, 'GPU_OLD', 'Старая линейка видеокарт', 
    NULL, 'GPU_NEW', 'Новая линейка видеокарт'
);
CALL GET_FULL_TREE(3);

-- CALL DEL_CLASS(3);
-- CALL GET_FULL_TREE(1);

-- тетсы ошибок
-- ошибки добавления

-- добавление дубликата ЕИ (код 796 уже есть)
CALL ADD_UM('796', 'штучка', 'Тест дубля', NULL, 1.0);

-- создание класса с несуществующей ЕИ (ID 999)
CALL ADD_CLASS(NULL, 999, 'FAIL', 'Неверная ЕИ');

-- дублирование SHORT_NAME у класса
CALL ADD_CLASS(1, 1, 'CPU', 'Процессоры 2');

-- добавление подкласса в класс, где уже есть товары (в ID 5 лежат Ryzen)
CALL ADD_CLASS(5, 1, 'NEW_CLSS', 'Новая архитектура');

-- добавление товара в корневой класс, у которой есть подклассы (в ID 2 - Процессоры)
CALL ADD_PRODUCT(2, 1, 'Неправильный товар', 'AT-001');

-- ошибки удаления и перемещения 

-- удаление единицы измерения, которая используется (ID 1 - шт)
CALL DEL_UM(1);

-- удаление класса, в котором есть товары (ID 5 - Десктопные)
CALL DEL_CLASS(5);

-- перемещение класса в класс с товарами (класс 7 в класс 5)
CALL MOVE_CLASS(7, 5);

-- перемещение товара в нетерминальный класс (товар 2 в класс 3)
CALL MOVE_PRODUCT(2, 3);

-- изменение порядка вывода у классов из разных классов (ID 5 из процессоров и ID 7 из видеокарт)
CALL SWAP_SORT_ORDER(5, 7);

-- ошибки циклов

-- попытка положить класс сам в себя
CALL MOVE_CLASS(1, 1);

-- попытка создания глубокого циклп. Пытаемся положить процессоры (ID 2) внутрь серверных (ID 6),
-- которые лежат в Процессорах
CALL MOVE_CLASS(2, 6);

-- делаем цикл физически (класс 2 кладем в класс 6)
SET FOREIGN_KEY_CHECKS = 0;
UPDATE PRODUCT_CLASSIFIER SET MAIN_CLASSIFIER = 6 WHERE ID_CLASSIFIER = 2;
SET FOREIGN_KEY_CHECKS = 1;

-- запускаем диагностику, она должна найти цикл и показать путь
CALL DIAGNOSE_CYCLES();

SET FOREIGN_KEY_CHECKS = 0;
UPDATE PRODUCT_CLASSIFIER SET MAIN_CLASSIFIER = 1 WHERE ID_CLASSIFIER = 2;
SET FOREIGN_KEY_CHECKS = 1;

-- запускаем диагностику, она уже не должна найти цикл и показать путь
CALL DIAGNOSE_CYCLES();
*/


-- Блок с тестированием перечислений

-- ТЕСТИРОВАНИЕ ПЕРЕЧИСЛЕНИЙ 

-- создаем папку для справочников перечислений в корне (ID родителя = 1)
CALL ADD_CLASS(@class_root, 1, 'ENUMS', 'Справочники перечислений');
SET @enums_folder_id = LAST_INSERT_ID(); -- запоминаем ID папки

-- создаем сами классы-перечисления внутри папки ENUMS
CALL ADD_CLASS(@enums_folder_id, 1, 'SOCKETS', 'Сокеты процессоров');
SET @sock_id = LAST_INSERT_ID(); -- запоминаем ID перечисления Сокетов

CALL ADD_CLASS(@enums_folder_id, 1, 'DELIVERY', 'Тип поставки');
SET @deliv_id = LAST_INSERT_ID(); -- запоминаем ID перечисления Поставок

-- заполняем перечисление "Сокеты" 
CALL ADD_ENUM_VAL(@sock_id, 'AM4', 'Socket AM4', NULL, NULL, NULL);
SET @pos_am4 = LAST_INSERT_ID();

CALL ADD_ENUM_VAL(@sock_id, 'AM5', 'Socket AM5', NULL, NULL, 'icons\AM5.jpg');
SET @pos_am5 = LAST_INSERT_ID();

CALL ADD_ENUM_VAL(@sock_id, 'LGA1700', 'Socket LGA1700', NULL, NULL, NULL);
SET @pos_lga = LAST_INSERT_ID();

-- заполняем перечисление "Тип поставки"
CALL ADD_ENUM_VAL(@deliv_id, 'BOX', 'Коробочная версия', NULL, NULL, NULL);
SET @pos_box = LAST_INSERT_ID();

CALL ADD_ENUM_VAL(@deliv_id, 'OEM', 'Только процессор', NULL, NULL, NULL);

-- выводим список всех перечислений в базе 
CALL GET_CLASSES_WITH_ENUMS();

-- вводим значения конкретного перечисления (GET_ENUM_LIST)
CALL GET_ENUM_LIST(@sock_id);

-- редактирование значения (EDIT_ENUM_VAL)
-- изменим "BOX", добавив вес упаковки 0.5 кг в поле DOUBLE_VAL
CALL EDIT_ENUM_VAL(@pos_box, 'Retail BOX (Полная упаковка)', 0.5, NULL, NULL);
CALL GET_ENUM_LIST(@deliv_id);

-- изменение порядка вывода 
-- поменяем местами AM4 и AM5 в списке 
CALL SWAP_ENUM_VAL(@pos_am4, @pos_am5);
CALL GET_ENUM_LIST(@sock_id);


-- удаление значения 
-- удалим LGA1700 
CALL DEL_ENUM_VAL(@pos_lga);
CALL GET_ENUM_LIST(@sock_id);

-- очистка списка значений
CALL CLEAR_ENUM_VALUES(@deliv_id);
CALL GET_ENUM_LIST(@deliv_id);

-- Тесты ошибок
/*
-- попытка добавить дубликат SHORT_NAME в одно перечисление
CALL ADD_ENUM_VAL(@sock_id, 'AM4', 'Дубликат AM4', NULL, NULL, NULL);

-- попытка добавить значение в несуществующий справочник 
CALL ADD_ENUM_VAL(9999, 'ERR', 'Ошибка', NULL, NULL, NULL);

-- попытка редактировать несуществующее значение 
CALL EDIT_ENUM_VAL(9999, 'ERR', NULL, NULL, NULL);

-- попытка поменять местами значения из РАЗНЫХ справочников (AM4 и BOX)
CALL SWAP_ENUM_VAL(@pos_am4, @pos_box);
*/


-- ТЕСТИРОВАНИЕ ХАРАКТЕРИСТИК (ПРОЦЕДУРЫ 26-40)
-- для этого блока необходимо, чтобы блок ТЕСТИРОВАНИЕ ПЕРЕЧИСЛЕНИЙ был раскомментирован и выполнен


-- подготовка базовых типов данных (создаем класс и сами типы в классификаторе)
CALL ADD_CLASS(@class_root, 1, 'DATA_TYPES', 'Базовые типы данных');
SET @types_folder_id = LAST_INSERT_ID();

CALL ADD_CLASS(@types_folder_id, 1, 'TYPE_STR', 'Строковый тип');
SET @type_str = LAST_INSERT_ID();

CALL ADD_CLASS(@types_folder_id, 1, 'TYPE_INT', 'Целочисленный тип');
SET @type_int = LAST_INSERT_ID();

CALL ADD_CLASS(@types_folder_id, 1, 'TYPE_DBL', 'Вещественный тип');
SET @type_dbl = LAST_INSERT_ID();

-- добавим единицу измерения "ГГц" для процессоров
CALL ADD_UM('Hz', 'ГГц', 'Гигагерц', NULL, 1.0);
SET @um_ghz = LAST_INSERT_ID();

-- создание параметров (26. ADD_PARAMETER)
CALL ADD_PARAMETER('FREQ', 'Базовая частота', @um_ghz, @type_dbl);
SET @param_freq = LAST_INSERT_ID();

CALL ADD_PARAMETER('CORES', 'Количество ядер', 1, @type_int); -- ЕИ: шт (ID=1)
SET @param_cores = LAST_INSERT_ID();

CALL ADD_PARAMETER('ARCH', 'Архитектура', NULL, @type_str);
SET @param_arch = LAST_INSERT_ID();

-- параметр-перечисление (тип данных это ссылка на класс справочника сокетов)
CALL ADD_PARAMETER('SOCK', 'Сокет', NULL, @sock_id);
SET @param_sock = LAST_INSERT_ID();



-- привязка параметров к классу "Десктопные процессоры" (ID_CLASS = 5) 
-- 27. BIND_PARAM_TO_CLASS
CALL BIND_PARAM_TO_CLASS(@class_CPU_DESK, @param_freq, 2.0, 6.0); -- ограничения: 2.0 - 6.0 ГГц
CALL BIND_PARAM_TO_CLASS(@class_CPU_DESK, @param_cores, 2, 64);   -- ограничения: 2 - 64 ядра
CALL BIND_PARAM_TO_CLASS(@class_CPU_DESK, @param_arch, NULL, NULL);
CALL BIND_PARAM_TO_CLASS(@class_CPU_DESK, @param_sock, NULL, NULL);

-- вывод шаблона класса (31. GET_CLASS_PARAMS)
CALL GET_CLASS_PARAMS(@class_CPU_DESK);

-- наследование параметров (28. INHERIT_CLASS_PARAMS)
-- скопируем параметры в класс Серверные процессоры (ID_CLASS = 6)
CALL INHERIT_CLASS_PARAMS(5, 6);
CALL GET_CLASS_PARAMS(6);

SELECT * FROM PRODUCT_PARAMETER;
-- инициализация пустых параметров для товара (29. INIT_PRODUCT_PARAMS)
-- для Ryzen 5 7600X (ID_P = 1) и Ryzen 9 7950X (ID_P = 3)
CALL INIT_PRODUCT_PARAMS(1);
CALL INIT_PRODUCT_PARAMS(3);

-- заполнение характеристик (30. SET_PRODUCT_PARAM)
-- заполняем Ryzen 5 7600X
CALL SET_PRODUCT_PARAM(1, @param_freq, NULL, 4.7, NULL, NULL);
CALL SET_PRODUCT_PARAM(1, @param_cores, 6, NULL, NULL, NULL);
CALL SET_PRODUCT_PARAM(1, @param_arch, NULL, NULL, 'Zen 4', NULL);
CALL SET_PRODUCT_PARAM(1, @param_sock, NULL, NULL, NULL, @pos_am5); -- сокет AM5

-- заполняем Ryzen 9 7950X
CALL SET_PRODUCT_PARAM(3, @param_freq, NULL, 4.5, NULL, NULL);
CALL SET_PRODUCT_PARAM(3, @param_cores, 16, NULL, NULL, NULL);
CALL SET_PRODUCT_PARAM(3, @param_arch, NULL, NULL, 'Zen 4', NULL);
CALL SET_PRODUCT_PARAM(3, @param_sock, NULL, NULL, NULL, @pos_am5);

-- просмотр заполненных характеристик товара (32. GET_PRODUCT_PARAMS)
CALL GET_PRODUCT_PARAMS(1);

-- вывод всех издеий класса с их характеристиками (39. GET_CLASS_PRODUCTS_WITH_PARAMS)
CALL GET_CLASS_PRODUCTS_WITH_PARAMS(@class_CPU_DESK);

-- поиск процессоров с частотой от 4.6 до 5.0 (33. FIND_PRODUCTS_BY_PARAM)
CALL FIND_PRODUCTS_BY_PARAM(@class_CPU_DESK, @param_freq, 4.6, 5.0);

-- поиск процессоров с архитектурой "Zen 4" (37. FIND_PRODUCTS_BY_STR_PARAM)
CALL FIND_PRODUCTS_BY_STR_PARAM(@class_CPU_DESK, @param_arch, 'Zen 4');

-- поиск процессоров на сокете AM5 (38. FIND_PRODUCTS_BY_ENUM_PARAM)
CALL FIND_PRODUCTS_BY_ENUM_PARAM(@class_CPU_DESK, @param_sock, @pos_am5);


-- добавим единицу измерения "МБ"
CALL ADD_UM('MB', 'МБ', 'Мегабайт ', NULL, 1.0);
SET @um_mb = LAST_INSERT_ID();

-- работа с агрегатами
-- создаем агрегат "Кэш-память" и его компоненты
CALL ADD_PARAMETER('CACHE', 'Кэш-память', NULL, @type_str); -- сам агрегат
SET @param_cache = LAST_INSERT_ID();

CALL ADD_PARAMETER('L2', 'Кэш L2', @um_mb, @type_dbl);
SET @param_l2 = LAST_INSERT_ID();

CALL ADD_PARAMETER('L3', 'Кэш L3', @um_mb, @type_dbl);
SET @param_l3 = LAST_INSERT_ID();
-- -----------------

-- вкладываем компоненты агрегата (34. ADD_AGGREGATE_COMPONENT)
CALL ADD_AGGREGATE_COMPONENT(@param_cache, @param_l2);
CALL ADD_AGGREGATE_COMPONENT(@param_cache, @param_l3);

-- просмотр состава (36. GET_AGGREGATE_COMPONENTS)
CALL GET_AGGREGATE_COMPONENTS(@param_cache);


-- привязка агрегата и заполнение данных

-- привязываем сам агрегат и его компоненты к классу "Десктопные процессоры" (ID_CLASS = 5)
-- BIND_AND_INIT_PARAM_TO_CLASS 40.
CALL BIND_AND_INIT_PARAM_TO_CLASS(@class_CPU_DESK, @param_cache, NULL, NULL);
CALL BIND_AND_INIT_PARAM_TO_CLASS(@class_CPU_DESK, @param_l2, 0.0, NULL);
CALL BIND_AND_INIT_PARAM_TO_CLASS(@class_CPU_DESK, @param_l3, 0.0, NULL);

-- заполняем характеристики для Ryzen 5 7600X (ID_PRODUCT = 1)
-- в сам агрегат (строкового типа) пишем общую сводку, а в компоненты (вещественного типа) - точные числа
CALL SET_PRODUCT_PARAM(1, @param_cache, NULL, NULL, '38 МБ (Общий объем)', NULL);
CALL SET_PRODUCT_PARAM(1, @param_l2, NULL, 6.0, NULL, NULL);
CALL SET_PRODUCT_PARAM(1, @param_l3, NULL, 32.0, NULL, NULL);

-- заполняем характеристики для AMD Ryzen 9 7950X (ID_PRODUCT = 3)
CALL SET_PRODUCT_PARAM(3, @param_cache, NULL, NULL, '80 МБ (Общий объем)', NULL);
CALL SET_PRODUCT_PARAM(3, @param_l2, NULL, 16.0, NULL, NULL);
CALL SET_PRODUCT_PARAM(3, @param_l3, NULL, 64.0, NULL, NULL);

-- выводим данные.
CALL GET_CLASS_PRODUCTS_WITH_PARAMS(@class_CPU_DESK);
/*
-- НОВЫЕ ТЕСТЫ
-- изменение порядка параметров (44. SWAP_CLASS_PARAM_SORT)
-- поменяем местами базовую частоту и количество ядер в Десктопных процессорах
CALL SWAP_CLASS_PARAM_SORT(5, @param_freq, @param_cores);
CALL GET_CLASS_PARAMS(5);

-- удаление компонента (35. DEL_AGGREGATE_COMPONENT)
CALL DEL_AGGREGATE_COMPONENT(@param_cache, @param_l2);
CALL GET_AGGREGATE_COMPONENTS(@param_cache);

-- каскадное удаление параметра из класса и товаров (43)
CALL DEL_CLASS_PARAM_CASCADE(5, @param_arch);
CALL GET_CLASS_PRODUCTS_WITH_PARAMS(5);

-- безопасное удаления параметра
-- создадим временный параметр
CALL ADD_PARAMETER('TEMP', 'тест', NULL, @type_str);
SET @param_temp = LAST_INSERT_ID();
-- привяжем к классу без товаров (временный класс ID_CLASS = 4)
CALL BIND_PARAM_TO_CLASS(4, @param_temp, NULL, NULL);
-- отвяжем паркаметр от класса
CALL GET_CLASS_PARAMS(4);
CALL DEL_CLASS_PARAM_SAFE(4, @param_temp);
CALL GET_CLASS_PARAMS(4);
-- удалим параметр
CALL DEL_PARAMETER(@param_temp);
SELECT * FROM PARAMETER;


-- тесты ошибок
-- добавление параметра с дублирующимся кодом
CALL ADD_PARAMETER('FREQ', 'Другая частота', NULL, @type_dbl);

-- запись двух значений разных типов одновременно
CALL SET_PRODUCT_PARAM(1, @param_freq, 10, 4.7, NULL, NULL);

-- выход за пределы ограничений (попытка установить частоту 10.0 при лимите 6.0)
CALL SET_PRODUCT_PARAM(1, @param_freq, NULL, 10.0, NULL, NULL);

-- зацикливание агрегата (попытка положить Кэш внутрь Кэша)
CALL ADD_AGGREGATE_COMPONENT(@param_cache, @param_cache);

-- НОВЫЕ ТЕСТЫ ОШИБОК
-- обмен агрегата с компонентом 
-- пытаемся поменять местами "Сокет" и компонент агрегата "Кэш L3"
CALL SWAP_CLASS_PARAM_SORT(5, @param_sock, @param_l3);

-- пытаемся удалить параметр "Архитектура" из "Десктопных процессоров" (ID_CLASS=5)
CALL DEL_CLASS_PARAM_SAFE(5, @param_arch);

-- пытаемся полностью удалить параметр "Базовая частота" из базы данных
CALL DEL_PARAMETER(@param_freq);
*/

-- SELECT * FROM PRODUCT_CLASSIFIER;

/*
SELECT prod.NAME 
FROM PRODUCT prod
-- присоединяем таблицу для проверки частоты
INNER JOIN PRODUCT_PARAMETER p1 ON prod.ID_PRODUCT = p1.ID_PRODUCT 
-- присоединяем таблицу для проверки ядер
INNER JOIN PRODUCT_PARAMETER p2 ON prod.ID_PRODUCT = p2.ID_PRODUCT 
WHERE prod.ID_CLASS = 5
  AND (p1.ID_PARAM = @param_freq AND p1.VAL_DOUBLE BETWEEN 4.0 AND 5.0)
  AND (p2.ID_PARAM = @param_cores AND p2.VAL_INT BETWEEN 8 AND 16 );
*/

/*
SELECT prod.ID_PRODUCT, prod.NAME
FROM PRODUCT prod
INNER JOIN PRODUCT_PARAMETER pp ON prod.ID_PRODUCT = pp.ID_PRODUCT
WHERE prod.ID_CLASS = 5 AND (
   (pp.ID_PARAM = @param_freq AND pp.VAL_DOUBLE >= 3.0)
   OR 
   (pp.ID_PARAM = @param_cores AND pp.VAL_INT >= 4)
)
GROUP BY prod.ID_PRODUCT, prod.NAME
-- оставляем только те товары, которые совпали по обоим условиям:
HAVING COUNT(DISTINCT pp.ID_PARAM) = 2;
*/

