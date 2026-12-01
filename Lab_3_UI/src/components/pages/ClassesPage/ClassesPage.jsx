import React, { useState, useEffect } from "react";
import {
  Typography, Input, Button, Tabs,
  Form, message, Table, Breadcrumb, Divider,
  Radio, Row, Col, Descriptions,
  Card, Tag, Alert,
} from "antd";
import {
  SearchOutlined, FolderOutlined, FileOutlined,
  GoldOutlined, SettingOutlined, UnorderedListOutlined,
  PlusOutlined, ArrowRightOutlined, DeleteOutlined,
  SwapOutlined, ColumnWidthOutlined
} from "@ant-design/icons";
import { useSuccessToast } from '../../shared/success-notice.js';
import "./ClassesPage.css";


const { Title, Text } = Typography;

const ClassesPage = ({ auth }) => {
  const [prepareSuccess, clearSuccess] = useSuccessToast();
  const isAdmin = auth?.role === "admin";

  const [workspaceId, setWorkspaceId] = useState(
    () => sessionStorage.getItem("savedClassId") || "0",
  );
  const [classInfo, setClassInfo] = useState(null);
  const [parents, setParents] = useState([]);
  const [terminals, setTerminals] = useState([]);
  const [childrenClasses, setChildrenClasses] = useState([]);
  const [products, setProducts] = useState([]);
  const [productsInfo, setProductsInfo] = useState(null);
  const [enums, setEnums] = useState([]);
  const [parameters, setParameters] = useState([]);
  const [loading, setLoading] = useState(false);

  const [formAdd] = Form.useForm();
  const [formMove] = Form.useForm();
  const [formSwap] = Form.useForm();
  const [formSplit] = Form.useForm();
  const [formDelete] = Form.useForm();

  //сохраняем ID в sessionStorage
  useEffect(() => {
    sessionStorage.setItem("savedClassId", workspaceId);
  }, [workspaceId]);

  //автоматически загружаем данные при открытии страницы (монтировании компонента)
  useEffect(() => {
    loadWorkspace();
  }, []);

  // функция отправки запросов
  const executeOperation = async (url, method, data) => {
    const showSuccess = prepareSuccess();
    try {
      //заменяем пустые строки на null
      const cleanedData = data
        ? Object.fromEntries(
            Object.entries(data).map(([k, v]) => [k, v === "" ? null : v]),
          )
        : null;

      const response = await fetch(url, {
        method: method,
        headers: { "Content-Type": "application/json" },
        body: cleanedData ? JSON.stringify(cleanedData) : null,
      });
      const result = await response.json();

      if (result.success) {
        showSuccess(result.message || "Операция успешно выполнена");
        return true;
      } else {
        message.error(result.error);
        return false;
      }
    } catch (err) {
      message.error("Ошибка соединения с сервером");
      return false;
    }
  };

  //загрузка рабочей области
  const loadWorkspace = async () => {
    //если введено пустое значение, null или не число — приводим к 0
    const targetId = !workspaceId || isNaN(workspaceId) ? 0 : parseInt(workspaceId, 10);

    setLoading(true);
    try {
      //получаем информацию о классе
      const infoRes = await fetch(
        `/api/classes/info/${targetId}`,
      );
      const infoData = await infoRes.json();
      if (infoData.success) setClassInfo(infoData.data);
      else setClassInfo(null);

      //получаем путь от корня (GET_CLASS_PARENTS)
      if (targetId !== 0) {
        const pRes = await fetch(
          `/api/classes/parents/${targetId}`,
        );
        const pData = await pRes.json();
        if (pData.success) setParents(pData.data);
      } else {
        setParents([]);
      }

      //получаем подклассы
      const cRes = await fetch(
        `/api/classes/children/${targetId}`,
      );
      const cData = await cRes.json();
      if (cData.success) setChildrenClasses(cData.data);

      //получаем изделия (GET_CLASS_PRODUCTS_WITH_PARAMS)
      const prodRes = await fetch(
        `/api/classes/products/${targetId}`,
      );
      const prodData = await prodRes.json();
      setProducts(prodData.success ? prodData.data : []);
      setProductsInfo(prodData.success ? prodData.info ?? null : null);

      //получаем перечисления (GET_ENUM_LIST)
      const enumRes = await fetch(
        `/api/classes/enums/${targetId}`,
      );
      const enumData = await enumRes.json();
      if (enumData.success) setEnums(enumData.data);

      //получаем параметры шаблона (GET_CLASS_PARAMS)
      const paramRes = await fetch(
        `/api/classes/parameters/${targetId}`,
      );
      const paramData = await paramRes.json();
      if (paramData.success) setParameters(paramData.data);

      //получаем терминальные классы (GET_TERMINAL_CLASSES)
      if (targetId !== 0) {
        const tRes = await fetch(
          `/api/classes/terminal/${targetId}`,
        );
        const tData = await tRes.json();
        if (tData.success) setTerminals(tData.data);
      } else {
        setTerminals([]); //для корня терминальные классы не выводим
      }
    } catch (e) {
      message.error("Ошибка при сборе данных класса");
    }
    setLoading(false);
  };

  const handleAdd = async (values) => {
    const success = await executeOperation("/api/classes", "POST", values);
    if (success) {
      formAdd.resetFields();
      loadWorkspace();
    }
  };

  const handleMove = async (values) => {
    const success = await executeOperation("/api/classes/move", "PUT", values);
    if (success) {
      formMove.resetFields();
      loadWorkspace();
    }
  };

  const handleSwap = async (values) => {
    const success = await executeOperation("/api/classes/swap", "PUT", values);
    if (success) {
      formSwap.resetFields();
      loadWorkspace();
    }
  };

  const handleSplit = async (values) => {
    const success = await executeOperation(
      "/api/classes/split",
      "POST",
      values,
    );
    if (success) {
      formSplit.resetFields();
      loadWorkspace();
    }
  };

  const handleDelete = async (values) => {
    const isCascade = values.delete_type === "cascade";
    const success = await executeOperation(
      `/api/classes/${values.id_classifier}?cascade=${isCascade}`,
      "DELETE",
    );
    if (success) {
      formDelete.resetFields();
      loadWorkspace();

      if (values.id_classifier.toString() === workspaceId.toString()) {
        setWorkspaceId("0");
      }
    }
  };

  const childColumns = [
    {
      title: "ID подкласса",
      dataIndex: "ID_CLASSIFIER",
      key: "ID_CLASSIFIER",
      width: 120,
    },
    { title: "Код класса", dataIndex: "SHORT_NAME", key: "SHORT_NAME" },
    { title: "Наименование подкласса", dataIndex: "NAME", key: "NAME" },
  ];

  const terminalColumns = [
    {
      title: "ID",
      dataIndex: "ID_CLASSIFIER",
      key: "ID_CLASSIFIER",
      width: 100,
    },
    { title: "Код", dataIndex: "SHORT_NAME", key: "SHORT_NAME", width: 150 },
    { title: "Название терминального класса", dataIndex: "NAME", key: "NAME" },
  ];

  const productColumns = [
    {
      title: "ID Товара",
      dataIndex: "ID_Товара",
      key: "ID_Товара",
      width: 100,
    },
    { title: "Артикул", dataIndex: "Артикул", key: "Артикул", width: 150 },
    {
      title: "Наименование изделия",
      dataIndex: "Наименование",
      key: "Наименование",
      width: 250,
    },
    {
      title: "Характеристики",
      dataIndex: "Характеристики",
      key: "Характеристики",
    },
  ];

  const paramColumns = [
    { title: "Порядок", dataIndex: "Порядок", key: "Порядок", width: 90 },
    { title: "ID", dataIndex: "ID_Параметра", key: "ID_Параметра", width: 80 },
    { title: "Код", dataIndex: "Код", key: "Код" },
    {
      title: "Название характеристики",
      dataIndex: "Название_Характеристики",
      key: "Название_Характеристики",
    },
    { title: "Тип данных", dataIndex: "Тип_Данных", key: "Тип_Данных" },
    { title: "ЕИ", dataIndex: "Единица_Измерения", key: "Единица_Измерения" },
    { title: "Мин", dataIndex: "Мин_Значение", key: "Мин_Значение" },
    { title: "Макс", dataIndex: "Макс_Значение", key: "Макс_Значение" },
  ];

  const enumColumns = [
    { title: "№", dataIndex: "SORT_NUM", key: "SORT_NUM", width: 90 },
    { title: "ID позиции", dataIndex: "ID_POS", key: "ID_POS", width: 110 },
    { title: "Код значения", dataIndex: "SHORT_NAME", key: "SHORT_NAME" },
    { title: "Полное значение перечисления", dataIndex: "NAME", key: "NAME" },
    { title: "Вещ. число", dataIndex: "DOUBLE_VAL", key: "DOUBLE_VAL" },
    { title: "Цел. число", dataIndex: "INT_VAL", key: "INT_VAL" },
    { title: "Картинка", dataIndex: "PIC_VAL", key: "PIC_VAL" },
  ];

  //вкладки для рабочей области
  const workspaceTabs = [
    {
      key: "subclasses",
      label: (
        <span>
          <FolderOutlined /> Подклассы ({childrenClasses.length})
        </span>
      ),
      children: (
        <Table
          dataSource={childrenClasses}
          columns={childColumns}
          rowKey="ID_CLASSIFIER"
          size="small"
          pagination={{ pageSize: 5 }}
        />
      ),
    },
    {
      key: "terminals",
      label: (
        <span>
          <FileOutlined /> Терминальные ({terminals.length})
        </span>
      ),
      children: (
        <Table
          dataSource={terminals}
          columns={terminalColumns}
          rowKey="ID_CLASSIFIER"
          size="small"
          pagination={{ pageSize: 5 }}
        />
      ),
    },
    {
      key: "products",
      label: (
        <span>
          <GoldOutlined /> Изделия ({products.length})
        </span>
      ),
      children: (
        <>
          {productsInfo && <Alert title={productsInfo} type="info" showIcon />}
          <Table
            dataSource={products}
            columns={productColumns}
            rowKey="ID_Товара"
            size="small"
            pagination={{ pageSize: 5 }}
          />
        </>
      ),
    },
    {
      key: "params",
      label: (
        <span>
          <SettingOutlined /> Шаблон параметров ({parameters.length})
        </span>
      ),
      children: (
        <Table
          dataSource={parameters}
          columns={paramColumns}
          rowKey="ID_Параметра"
          size="small"
          pagination={{ pageSize: 5 }}
        />
      ),
    },
    {
      key: "enums",
      label: (
        <span>
          <UnorderedListOutlined /> Значения перечислений ({enums.length})
        </span>
      ),
      children: (
        <Table
          dataSource={enums}
          columns={enumColumns}
          rowKey="ID_POS"
          size="small"
          pagination={{ pageSize: 5 }}
        />
      ),
    },
  ];

  //вкладки для функций управления
  const functionTabs = [
    {
      key: "add",
      label: <span><PlusOutlined/> Добавить класс</span>,
      children: (
        <Form
          form={formAdd}
          layout="vertical"
          onFinish={handleAdd}
          className="action-form"
        >
          <Row gutter={16}>
            <Col span={12}>
              <Form.Item
                name="main_classifier"
                label="ID Родителя (0 для корня)"
              >
                <Input type="number" />
              </Form.Item>
            </Col>
            <Col span={12}>
              <Form.Item name="id_um" label="ID Единицы измерения количества">
                <Input type="number" />
              </Form.Item>
            </Col>
          </Row>
          <Form.Item
            name="short_name"
            label="Код "
            rules={[{ required: true }]}
          >
            <Input />
          </Form.Item>
          <Form.Item name="name" label="Название" rules={[{ required: true }]}>
            <Input />
          </Form.Item>
          <Button type="primary" htmlType="submit">
            Создать класс
          </Button>
        </Form>
      ),
    },
    {
      key: "move",
      label: <span><ArrowRightOutlined/> Переместить</span>,
      children: (
        <Form
          form={formMove}
          layout="vertical"
          onFinish={handleMove}
          className="action-form"
        >
          <Form.Item
            name="id_classifier"
            label="ID перемещаемого класса"
            rules={[{ required: true }]}
          >
            <Input type="number" />
          </Form.Item>
          <Form.Item
            name="new_parent_id"
            label="ID нового родителя (0 для корня)"
          >
            <Input type="number" />
          </Form.Item>
          <Button type="primary" htmlType="submit">
            Переместить
          </Button>
        </Form>
      ),
    },
    {
      key: "swap",
      label: <span><SwapOutlined/> Изменить порядок</span>,
      children: (
        <Form
          form={formSwap}
          layout="vertical"
          onFinish={handleSwap}
          className="action-form"
        >
          <Row gutter={16}>
            <Col span={12}>
              <Form.Item
                name="id_1"
                label="ID первого класса"
                rules={[{ required: true }]}
              >
                <Input type="number" />
              </Form.Item>
            </Col>
            <Col span={12}>
              <Form.Item
                name="id_2"
                label="ID второго класса"
                rules={[{ required: true }]}
              >
                <Input type="number" />
              </Form.Item>
            </Col>
          </Row>
          <Button type="primary" htmlType="submit">
            Поменять местами
          </Button>
        </Form>
      ),
    },
    {
      key: "split",
      label: <span><ColumnWidthOutlined /> Разделить класс</span>,
      children: (
        <Form
          form={formSplit}
          layout="vertical"
          onFinish={handleSplit}
          className="action-form"
        >
          <Form.Item
            name="id_class"
            label="ID разделяемого класса"
            rules={[{ required: true }]}
          >
            <Input type="number" />
          </Form.Item>
          <Divider>Подкласс 1 (Сюда уйдут товары)</Divider>
          <Row gutter={16}>
            <Col span={8}>
              <Form.Item name="id_um_1" label="ID ЕИ Количества">
                <Input type="number" />
              </Form.Item>
            </Col>
            <Col span={8}>
              <Form.Item
                name="short_name_1"
                label="Код 1"
                rules={[{ required: true }]}
              >
                <Input />
              </Form.Item>
            </Col>
            <Col span={8}>
              <Form.Item
                name="name_1"
                label="Имя 1"
                rules={[{ required: true }]}
              >
                <Input />
              </Form.Item>
            </Col>
          </Row>
          <Divider>Подкласс 2</Divider>
          <Row gutter={16}>
            <Col span={8}>
              <Form.Item name="id_um_2" label="ID ЕИ Количества">
                <Input type="number" />
              </Form.Item>
            </Col>
            <Col span={8}>
              <Form.Item
                name="short_name_2"
                label="Код 2"
                rules={[{ required: true }]}
              >
                <Input />
              </Form.Item>
            </Col>
            <Col span={8}>
              <Form.Item
                name="name_2"
                label="Имя 2"
                rules={[{ required: true }]}
              >
                <Input />
              </Form.Item>
            </Col>
          </Row>
          <Button type="primary" htmlType="submit">
            Разделить
          </Button>
        </Form>
      ),
    },
    {
      key: "delete",
      label: <span><DeleteOutlined /> Удалить</span>, 
      children: (
        <Form
          form={formDelete}
          layout="vertical"
          onFinish={handleDelete}
          className="action-form"
          initialValues={{ delete_type: "safe" }}
        >
          <Form.Item
            name="id_classifier"
            label="ID удаляемого класса"
            rules={[{ required: true }]}
          >
            <Input type="number" />
          </Form.Item>
          <Form.Item name="delete_type" label="Режим удаления">
            <Radio.Group>
              <Radio value="safe">Безопасное (Сохранить подклассы)</Radio>
              <Radio value="cascade">Каскадное (Удалить ветку)</Radio>
            </Radio.Group>
          </Form.Item>
          <Button type="primary" danger htmlType="submit">
            Выполнить удаление
          </Button>
        </Form>
      ),
    },
  ];

  return (
    <div className="classes-page-wrapper">
      {/* рабочая область */}
      <div className="workspace-area">
        <Title level={4}>Анализ класса</Title>
        <div className="search-block">
          <div>
            <Text type="secondary" style={{marginRight: "5px"}}>ID класса:</Text>
            <Input
              value={workspaceId}
              onChange={(e) => setWorkspaceId(e.target.value)}
              onPressEnter={loadWorkspace}
              placeholder="Введите ID (например, 2)"
              style={{ width: 200, marginTop: 8 }}
            />
          </div>
          <Button
            type="primary"
            icon={<SearchOutlined />}
            onClick={loadWorkspace}
            loading={loading}
          >
            Загрузить данные
          </Button>
        </div>

        {/* Вывод данных найденного класса */}
        {classInfo && (
          <Card
            size="small"
            style={{ marginBottom: 20, background: "#fafafa" }}
          >
            <Descriptions title="Данные класса" column={2} size="small">
              <Descriptions.Item label="Наименование класса">
                <b>{classInfo.NAME}</b>
              </Descriptions.Item>
              <Descriptions.Item label="Код класса ">
                <Tag color="blue">{classInfo.SHORT_NAME}</Tag>
              </Descriptions.Item>
            </Descriptions>
          </Card>
        )}

        {parents.length > 0 && (
          <div style={{ marginBottom: 24 }}>
            <Text strong>Путь от корня:</Text>
            <Breadcrumb
              style={{
                marginTop: 8,
                padding: "12px 16px",
                background: "#fafafa",
                borderRadius: 6,
              }}
              items={[
                ...parents.map((p) => ({
                  key: p.ID_CLASSIFIER,
                  title: (<><FolderOutlined /> {p.NAME} ({p.SHORT_NAME})</>),
                })),
                {
                  key: "current",
                  title: (<><FolderOutlined style={{ color: "#1890ff" }} /> Выбранный класс</>),
                },
              ]}
            />
          </div>
        )}

        {/* Сводные таблицы в рабочей области */}
        <div className="workspace-results">
          <Tabs
            defaultActiveKey="subclasses"
            onChange={clearSuccess}
            items={workspaceTabs}
            type="card"
          />
        </div>
      </div>

      {/* функции */}
      {isAdmin && 
        <div className="functions-area">
          <Title level={4}>Операции с классами</Title>
          <Tabs defaultActiveKey="add" onChange={clearSuccess} items={functionTabs} />
        </div>
      }
      
    </div>
  );
};

export default ClassesPage;
