from flask import Flask, jsonify, request
from flask_cors import CORS
import mysql.connector
import os
from dotenv import load_dotenv

load_dotenv()

app = Flask(__name__)
CORS(app)


# функция для подключения к БД
def get_db_connection():
    return mysql.connector.connect(
        host=os.getenv("DB_HOST"),
        port=int(os.getenv("DB_PORT", 3306)),
        user=os.getenv("DB_USER"),
        password=os.getenv("DB_PASSWORD"),
        database=os.getenv("DB_NAME"),
    )


@app.route("/api/tree", methods=["GET"])
def get_tree():
    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)

    try:
        cursor.execute(
            "SELECT ID_CLASSIFIER FROM PRODUCT_CLASSIFIER WHERE MAIN_CLASSIFIER IS NULL LIMIT 1"
        )
        root_row = cursor.fetchone()

        if not root_row:
            return jsonify([])

        root_id = root_row["ID_CLASSIFIER"]

        cursor.callproc("GET_FULL_TREE", [root_id])

        results = []
        for result in cursor.stored_results():
            results.extend(result.fetchall())

        return jsonify(results)
    except Exception as e:
        return jsonify({"error": str(e)}), 500
    finally:
        cursor.close()
        conn.close()


# функция для вызова процедур, меняющих данные
def execute_proc(proc_name, args):
    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)
    try:
        cursor.callproc(proc_name, args)
        conn.commit()

        result_message = "Операция выполнена"
        for result in cursor.stored_results():
            rows = result.fetchall()
            if rows and "Result" in rows[0]:
                result_message = rows[0]["Result"]

        return jsonify({"success": True, "message": result_message})
    except Exception as e:
        return jsonify({"success": False, "error": str(e)}), 400
    finally:
        cursor.close()
        conn.close()


@app.route("/api/classes/parents/<int:class_id>", methods=["GET"])
def get_class_parents(class_id):
    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)
    try:
        cursor.callproc("GET_CLASS_PARENTS", [class_id])
        results = []
        for result in cursor.stored_results():
            results.extend(result.fetchall())
        return jsonify({"success": True, "data": results})
    except Exception as e:
        return jsonify({"success": False, "error": str(e)}), 400
    finally:
        cursor.close()
        conn.close()


@app.route("/api/classes/terminal/<int:class_id>", methods=["GET"])
def get_terminal_classes(class_id):
    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)
    try:
        cursor.callproc("GET_TERMINAL_CLASSES", [class_id])
        results = []
        for result in cursor.stored_results():
            results.extend(result.fetchall())
        return jsonify({"success": True, "data": results})
    except Exception as e:
        return jsonify({"success": False, "error": str(e)}), 400
    finally:
        cursor.close()
        conn.close()


@app.route("/api/classes", methods=["POST"])
def add_class():
    data = request.json
    return execute_proc(
        "ADD_CLASS",
        [
            data.get("main_classifier"),
            data.get("id_um"),
            data.get("short_name"),
            data.get("name"),
        ],
    )


@app.route("/api/classes/move", methods=["PUT"])
def move_class():
    data = request.json
    return execute_proc("MOVE_CLASS", [data["id_classifier"], data["new_parent_id"]])


@app.route("/api/classes/swap", methods=["PUT"])
def swap_class():
    data = request.json
    return execute_proc("SWAP_SORT_ORDER", [data["id_1"], data["id_2"]])


@app.route("/api/classes/split", methods=["POST"])
def split_class():
    data = request.json
    return execute_proc(
        "SPLIT_CLASS",
        [
            data["id_class"],
            data.get("id_um_1"),
            data["short_name_1"],
            data["name_1"],
            data.get("id_um_2"),
            data["short_name_2"],
            data["name_2"],
        ],
    )


@app.route("/api/classes/<int:class_id>", methods=["DELETE"])
def delete_class(class_id):
    # если передан параметр cascade=true, вызываем каскадное удаление
    is_cascade = request.args.get("cascade", "false").lower() == "true"
    proc_name = "CASCADE_DELETE_CLASS" if is_cascade else "DEL_CLASS"
    return execute_proc(proc_name, [class_id])


# получение базовой информации о классе
@app.route("/api/classes/info/<int:class_id>", methods=["GET"])
def get_class_info(class_id):
    if class_id == 0:
        return jsonify(
            {
                "success": True,
                "data": {"NAME": "Корень классификатора", "SHORT_NAME": "ROOT"},
            }
        )

    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)
    try:
        cursor.execute(
            "SELECT NAME, SHORT_NAME FROM PRODUCT_CLASSIFIER WHERE ID_CLASSIFIER = %s",
            (class_id,),
        )
        row = cursor.fetchone()
        if row:
            return jsonify({"success": True, "data": row})
        return jsonify({"success": False, "error": "Класс не найден"}), 404
    except Exception as e:
        return jsonify({"success": False, "error": str(e)}), 400
    finally:
        cursor.close()
        conn.close()


# получение потомков класса (подклассов)
@app.route("/api/classes/children/<int:class_id>", methods=["GET"])
def get_class_children(class_id):
    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)
    try:
        if class_id == 0:
            cursor.execute(
                "SELECT ID_CLASSIFIER, SHORT_NAME, NAME, SORT_ORDER FROM PRODUCT_CLASSIFIER WHERE MAIN_CLASSIFIER IS NULL ORDER BY SORT_ORDER ASC"
            )
        else:
            cursor.execute(
                "SELECT ID_CLASSIFIER, SHORT_NAME, NAME, SORT_ORDER FROM PRODUCT_CLASSIFIER WHERE MAIN_CLASSIFIER = %s ORDER BY SORT_ORDER ASC",
                (class_id,),
            )
        rows = cursor.fetchall()
        return jsonify({"success": True, "data": rows})
    except Exception as e:
        return jsonify({"success": False, "error": str(e)}), 400
    finally:
        cursor.close()
        conn.close()


# изделия класса (GET_CLASS_PRODUCTS_WITH_PARAMS)
@app.route("/api/classes/products/<int:class_id>", methods=["GET"])
def get_class_products(class_id):
    if class_id == 0:
        return jsonify(
            {"success": True, "data": []}
        )  # у корня не может быть прямых изделий
    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)
    try:
        cursor.callproc("GET_CLASS_PRODUCTS_WITH_PARAMS", [class_id])
        results = []
        for result in cursor.stored_results():
            results.extend(result.fetchall())
        return jsonify({"success": True, "data": results})
    except Exception as e:
        # если класс не терминальный, процедура выдаст SIGNAL
        return jsonify({"success": True, "data": [], "info": str(e)})
    finally:
        cursor.close()
        conn.close()


# перечисления класса (GET_ENUM_LIST)
@app.route("/api/classes/enums/<int:class_id>", methods=["GET"])
def get_class_enums(class_id):
    if class_id == 0:
        return jsonify({"success": True, "data": []})
    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)
    try:
        cursor.callproc("GET_ENUM_LIST", [class_id])
        results = []
        for result in cursor.stored_results():
            results.extend(result.fetchall())
        return jsonify({"success": True, "data": results})
    except Exception as e:
        return jsonify({"success": False, "error": str(e)}), 400
    finally:
        cursor.close()
        conn.close()


# ЕДИНИЦЫ ИЗМЕРЕНИЯ


# получение всего списка единиц измерения
@app.route("/api/units", methods=["GET"])
def get_all_units():
    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)
    try:
        cursor.execute(
            "SELECT ID_UM, CODE, SHORT_NAME, NAME, BASE_UM_ID, MULTIPLIER FROM UNITS_OF_MEASURE ORDER BY ID_UM ASC"
        )
        rows = cursor.fetchall()
        return jsonify({"success": True, "data": rows})
    except Exception as e:
        return jsonify({"success": False, "error": str(e)}), 400
    finally:
        cursor.close()
        conn.close()


# получение конвертации (GET_UM_CONVERSION)
@app.route("/api/units/conversion/<int:um_id>", methods=["GET"])
def get_um_conversion(um_id):
    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)
    try:
        cursor.execute("SELECT GET_UM_CONVERSION(%s) AS ConversionRule", (um_id,))
        row = cursor.fetchone()
        if row:
            return jsonify({"success": True, "data": row["ConversionRule"]})
        return jsonify({"success": False, "error": "ЕИ не найдена"}), 404
    except Exception as e:
        return jsonify({"success": False, "error": str(e)}), 400
    finally:
        cursor.close()
        conn.close()


# добавление единицы измерения
@app.route("/api/units", methods=["POST"])
def add_unit():
    data = request.json
    return execute_proc(
        "ADD_UM",
        [
            data.get("code"),
            data.get("short_name"),
            data.get("name"),
            data.get("base_um_id"),
            data.get("multiplier"),
        ],
    )


# удаление единицы измерения
@app.route("/api/units/<int:um_id>", methods=["DELETE"])
def delete_unit(um_id):
    return execute_proc("DEL_UM", [um_id])


# СПРАВОЧНИК ПЕРЕЧИСЛЕНИЙ


# получение списка всех позиций конкретного перечисления (GET_ENUM_LIST)
@app.route("/api/enums/list/<int:enum_id>", methods=["GET"])
def get_enum_list(enum_id):
    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)
    try:
        cursor.callproc("GET_ENUM_LIST", [enum_id])
        results = []
        for result in cursor.stored_results():
            results.extend(result.fetchall())
        return jsonify({"success": True, "data": results})
    except Exception as e:
        return jsonify({"success": False, "error": str(e)}), 400
    finally:
        cursor.close()
        conn.close()


# добавление новой позиции перечисления (ADD_ENUM_VAL)
@app.route("/api/enums/val", methods=["POST"])
def add_enum_val():
    data = request.json
    return execute_proc(
        "ADD_ENUM_VAL",
        [
            data.get("id_enum"),
            data.get("short_name"),
            data.get("name"),
            data.get("double_val"),
            data.get("int_val"),
            data.get("pic_val"),
        ],
    )


# редактирование параметров значения перечисления (EDIT_ENUM_VAL)
@app.route("/api/enums/val", methods=["PUT"])
def edit_enum_val():
    data = request.json
    return execute_proc(
        "EDIT_ENUM_VAL",
        [
            data.get("id_pos"),
            data.get("name"),
            data.get("double_val"),
            data.get("int_val"),
            data.get("pic_val"),
        ],
    )


# изменение порядка вывода значений перечисления (SWAP_ENUM_VAL)
@app.route("/api/enums/swap", methods=["PUT"])
def swap_enum_val():
    data = request.json
    return execute_proc("SWAP_ENUM_VAL", [data["id_pos_1"], data["id_pos_2"]])


# удаление значения перечисления по ID (DEL_ENUM_VAL)
@app.route("/api/enums/val/<int:pos_id>", methods=["DELETE"])
def delete_enum_val(pos_id):
    return execute_proc("DEL_ENUM_VAL", [pos_id])


# очистка всего списка значений перечисления (CLEAR_ENUM_VALUES)
@app.route("/api/enums/clear/<int:enum_id>", methods=["DELETE"])
def clear_enum_values(enum_id):
    return execute_proc("CLEAR_ENUM_VALUES", [enum_id])


# получение списка всех классов со значениями перечислений (GET_CLASSES_WITH_ENUMS)
@app.route("/api/enums/dictionaries", methods=["GET"])
def get_classes_with_enums():
    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)
    try:
        cursor.callproc("GET_CLASSES_WITH_ENUMS")
        results = []
        for result in cursor.stored_results():
            results.extend(result.fetchall())
        return jsonify({"success": True, "data": results})
    except Exception as e:
        return jsonify({"success": False, "error": str(e)}), 400
    finally:
        cursor.close()
        conn.close()


# ПАРАМЕТРЫ


# получение списка параметров для конкретного класса (GET_CLASS_PARAMS)
@app.route("/api/parameters/class/<int:class_id>", methods=["GET"])
def get_class_parameters_list(class_id):
    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)
    try:
        cursor.callproc("GET_CLASS_PARAMS", [class_id])
        results = []
        for result in cursor.stored_results():
            results.extend(result.fetchall())
        return jsonify({"success": True, "data": results})
    except Exception as e:
        return jsonify({"success": False, "error": str(e)}), 400
    finally:
        cursor.close()
        conn.close()


# создание нового параметра (ADD_PARAMETER)
@app.route("/api/parameters/global", methods=["POST"])
def add_global_parameter():
    data = request.json
    return execute_proc(
        "ADD_PARAMETER",
        [
            data.get("short_name"),
            data.get("name"),
            data.get("id_um"),
            data.get("id_type"),
        ],
    )


# привязка параметра к классу с инициализацией (BIND_AND_INIT_PARAM_TO_CLASS)
@app.route("/api/parameters/bind", methods=["POST"])
def bind_parameter_to_class():
    data = request.json
    return execute_proc(
        "BIND_AND_INIT_PARAM_TO_CLASS",
        [
            data.get("id_class"),
            data.get("id_param"),
            data.get("min_val"),
            data.get("max_val"),
        ],
    )


# наследование параметров от класса-родителя (INHERIT_CLASS_PARAMS)
@app.route("/api/parameters/inherit", methods=["POST"])
def inherit_class_parameters():
    data = request.json
    return execute_proc(
        "INHERIT_CLASS_PARAMS",
        [data.get("parent_class_id"), data.get("child_class_id")],
    )


# изменение порядка вывода параметров (SWAP_CLASS_PARAM_SORT)
@app.route("/api/parameters/swap", methods=["PUT"])
def swap_class_parameters():
    data = request.json
    return execute_proc(
        "SWAP_CLASS_PARAM_SORT",
        [data.get("id_class"), data.get("id_param_1"), data.get("id_param_2")],
    )


# удаление (отвязка от класса или полное удаление) (DEL_CLASS_PARAM_SAFE, DEL_CLASS_PARAM_CASCADE, DEL_PARAMETER)
@app.route("/api/parameters/delete", methods=["DELETE"])
def delete_parameter_action():
    data = request.json
    action_type = data.get("action_type")

    if action_type == "safe_unbind":
        return execute_proc(
            "DEL_CLASS_PARAM_SAFE", [data.get("id_class"), data.get("id_param")]
        )
    elif action_type == "cascade_unbind":
        return execute_proc(
            "DEL_CLASS_PARAM_CASCADE", [data.get("id_class"), data.get("id_param")]
        )
    elif action_type == "global_delete":
        return execute_proc("DEL_PARAMETER", [data.get("id_param")])
    else:
        return (
            jsonify({"success": False, "error": "Неизвестный тип операции удаления"}),
            400,
        )


# параметры класса (GET_CLASS_PARAMS)
@app.route("/api/classes/parameters/<int:class_id>", methods=["GET"])
def get_class_parameters(class_id):
    if class_id == 0:
        return jsonify({"success": True, "data": []})
    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)
    try:
        cursor.callproc("GET_CLASS_PARAMS", [class_id])
        results = []
        for result in cursor.stored_results():
            results.extend(result.fetchall())
        return jsonify({"success": True, "data": results})
    except Exception as e:
        return jsonify({"success": False, "error": str(e)}), 400
    finally:
        cursor.close()
        conn.close()


# получение состава агрегата (GET_AGGREGATE_COMPONENTS)
@app.route("/api/parameters/aggregate/<int:agg_id>", methods=["GET"])
def get_aggregate_components(agg_id):
    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)
    try:
        cursor.callproc("GET_AGGREGATE_COMPONENTS", [agg_id])
        results = []
        for result in cursor.stored_results():
            results.extend(result.fetchall())
        return jsonify({"success": True, "data": results})
    except Exception as e:
        return jsonify({"success": False, "error": str(e)}), 400
    finally:
        cursor.close()
        conn.close()


# добавление компонента в агрегат (ADD_AGGREGATE_COMPONENT)
@app.route("/api/parameters/aggregate", methods=["POST"])
def add_aggregate_component():
    data = request.json
    return execute_proc(
        "ADD_AGGREGATE_COMPONENT", [data.get("id_aggregate"), data.get("id_child")]
    )


# ИЗДЕЛИЯ


# получение информации об изделии
@app.route("/api/products/info/<int:product_id>", methods=["GET"])
def get_product_info(product_id):
    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)
    try:
        cursor.execute(
            """
            SELECT p.ID_PRODUCT, p.ID_CLASS, p.NAME, p.ARTICLE, p.ID_UM, u.SHORT_NAME AS UM_NAME
            FROM PRODUCT p
            LEFT JOIN UNITS_OF_MEASURE u ON p.ID_UM = u.ID_UM
            WHERE p.ID_PRODUCT = %s
        """,
            (product_id,),
        )
        row = cursor.fetchone()
        if row:
            return jsonify({"success": True, "data": row})
        return jsonify({"success": False, "error": "Изделие не найдено"}), 404
    except Exception as e:
        return jsonify({"success": False, "error": str(e)}), 400
    finally:
        cursor.close()
        conn.close()


# путь к изделию от корня классификатора (GET_PRODUCT_PARENTS)
@app.route("/api/products/parents/<int:product_id>", methods=["GET"])
def get_product_parents(product_id):
    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)
    try:
        cursor.callproc("GET_PRODUCT_PARENTS", [product_id])
        results = []
        for result in cursor.stored_results():
            results.extend(result.fetchall())
        return jsonify({"success": True, "data": results})
    except Exception as e:
        return jsonify({"success": False, "error": str(e)}), 400
    finally:
        cursor.close()
        conn.close()


# получение заполненных характеристик изделия (GET_PRODUCT_PARAMS)
@app.route("/api/products/parameters/<int:product_id>", methods=["GET"])
def get_product_parameters(product_id):
    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)
    try:
        cursor.callproc("GET_PRODUCT_PARAMS", [product_id])
        results = []
        for result in cursor.stored_results():
            results.extend(result.fetchall())
        return jsonify({"success": True, "data": results})
    except Exception as e:
        return jsonify({"success": False, "error": str(e)}), 400
    finally:
        cursor.close()
        conn.close()


# добавление изделия (ADD_PRODUCT)
@app.route("/api/products", methods=["POST"])
def add_product():
    data = request.json
    return execute_proc(
        "ADD_PRODUCT",
        [
            data.get("id_class"),
            data.get("id_um"),
            data.get("name"),
            data.get("article"),
        ],
    )


# перемещение изделия (MOVE_PRODUCT)
@app.route("/api/products/move", methods=["PUT"])
def move_product():
    data = request.json
    return execute_proc(
        "MOVE_PRODUCT", [data.get("id_product"), data.get("new_class_id")]
    )


# удаление изделия (DEL_PRODUCT)
@app.route("/api/products/<int:product_id>", methods=["DELETE"])
def delete_product(product_id):
    return execute_proc("DEL_PRODUCT", [product_id])


# инициализация пустых параметров изделия (INIT_PRODUCT_PARAMS)
@app.route("/api/products/init_params", methods=["POST"])
def init_product_params():
    data = request.json
    return execute_proc("INIT_PRODUCT_PARAMS", [data.get("id_product")])


# установка конкретного значения характеристики (SET_PRODUCT_PARAM)
@app.route("/api/products/set_param", methods=["PUT"])
def set_product_param():
    data = request.json
    return execute_proc(
        "SET_PRODUCT_PARAM",
        [
            data.get("id_product"),
            data.get("id_param"),
            data.get("val_int"),
            data.get("val_double"),
            data.get("val_str"),
            data.get("id_enum_pos"),
        ],
    )


# получение всех изделий заданного класса и его потомков (GET_PRODUCTS_BY_CLASS)
@app.route("/api/products/by_class/<int:class_id>", methods=["GET"])
def get_products_by_class(class_id):
    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)
    try:
        cursor.callproc("GET_PRODUCTS_BY_CLASS", [class_id])
        results = []
        for result in cursor.stored_results():
            results.extend(result.fetchall())
        return jsonify({"success": True, "data": results})
    except Exception as e:
        return jsonify({"success": False, "error": str(e)}), 400
    finally:
        cursor.close()
        conn.close()


# получение всех параметров
@app.route("/api/parameters/global", methods=["GET"])
def get_all_global_parameters():
    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)
    try:
        cursor.execute("""
            SELECT p.ID_PARAM, p.SHORT_NAME, p.NAME, 
                   u.SHORT_NAME AS UM_NAME, c.NAME AS TYPE_NAME, p.ID_TYPE
            FROM PARAMETER p
            LEFT JOIN UNITS_OF_MEASURE u ON p.ID_UM = u.ID_UM
            LEFT JOIN PRODUCT_CLASSIFIER c ON p.ID_TYPE = c.ID_CLASSIFIER
            ORDER BY p.ID_PARAM ASC
        """)
        rows = cursor.fetchall()
        return jsonify({"success": True, "data": rows})
    except Exception as e:
        return jsonify({"success": False, "error": str(e)}), 400
    finally:
        cursor.close()
        conn.close()


# получение списка всех классов с параметрами
@app.route("/api/parameters/classes", methods=["GET"])
def get_classes_with_params():
    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)
    try:
        cursor.callproc("GET_CLASSES_WITH_PARAMS")
        results = []
        for result in cursor.stored_results():
            results.extend(result.fetchall())
        return jsonify({"success": True, "data": results})
    except Exception as e:
        return jsonify({"success": False, "error": str(e)}), 400
    finally:
        cursor.close()
        conn.close()


if __name__ == "__main__":
    app.run(debug=True, port=5000)
