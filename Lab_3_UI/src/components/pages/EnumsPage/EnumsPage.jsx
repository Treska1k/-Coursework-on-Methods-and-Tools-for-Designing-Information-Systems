import React, { useState, useEffect } from "react";
import {
  Typography,
  Input,
  Button,
  Tabs,
  Form,
  message,
  Table,
  Radio,
  Row,
  Col,
  Descriptions,
  Card,
  Tag,
  Divider,
  Alert,
} from "antd";
import {
  SearchOutlined,
  UnorderedListOutlined,
  PlusOutlined,
  EditOutlined,
  SwapOutlined,
  DeleteOutlined,
  DatabaseOutlined,
} from "@ant-design/icons";
import { useSuccessToast } from '../../shared/success-notice.js';
import "./EnumsPage.css";

const { Title, Text } = Typography;

const EnumsPage = ({ auth }) => {
  const [prepareSuccess, clearSuccess] = useSuccessToast();
  const isAdmin = auth?.role === "admin";

  const [workspaceId, setWorkspaceId] = useState(
    () => sessionStorage.getItem("savedEnumId") || "0",
  );
  const [classInfo, setClassInfo] = useState(null);
  const [enumItems, setEnumItems] = useState([]);
  const [enumDicts, setEnumDicts] = useState([]);
  const [loading, setLoading] = useState(false);

  const [formAdd] = Form.useForm();
  const [formEdit] = Form.useForm();
  const [formSwap] = Form.useForm();
  const [formDelete] = Form.useForm();

  useEffect(() => {
    sessionStorage.setItem("savedEnumId", workspaceId);
  }, [workspaceId]);

  useEffect(() => {
    loadWorkspace();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  const executeOperation = async (url, method, data) => {
    const showSuccess = prepareSuccess();
    try {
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

  const loadWorkspace = async () => {
    const targetId =
      !workspaceId || isNaN(workspaceId) ? 0 : parseInt(workspaceId, 10);

    setLoading(true);
    try {
      //получаем общую информацию о классе классификатора
      const infoRes = await fetch(
        `/api/classes/info/${targetId}`,
      );
      const infoData = await infoRes.json();
      if (infoData.success) setClassInfo(infoData.data);
      else setClassInfo(null);

      //получаем массив значений перечисления (GET_ENUM_LIST)
      const listRes = await fetch(
        `/api/enums/list/${targetId}`,
      );
      const listData = await listRes.json();
      if (listData.success) setEnumItems(listData.data);
      else setEnumItems([]);

      const dictsRes = await fetch(
        "/api/enums/dictionaries",
      );
      const dictsData = await dictsRes.json();
      if (dictsData.success) setEnumDicts(dictsData.data);
      else setEnumDicts([]);
    } catch (e) {
      message.error("Ошибка сбора данных перечислений");
    }
    setLoading(false);
  };

  const handleAdd = async (values) => {
    const success = await executeOperation("/api/enums/val", "POST", values);
    if (success) {
      formAdd.resetFields();
      loadWorkspace();
    }
  };

  const handleEdit = async (values) => {
    const success = await executeOperation("/api/enums/val", "PUT", values);
    if (success) {
      formEdit.resetFields();
      loadWorkspace();
    }
  };

  const handleSwap = async (values) => {
    const success = await executeOperation("/api/enums/swap", "PUT", values);
    if (success) {
      formSwap.resetFields();
      loadWorkspace();
    }
  };

  const handleDeleteClear = async (values) => {
    let success = false;
    if (values.action_type === "single") {
      success = await executeOperation(
        `/api/enums/val/${values.id_target}`,
        "DELETE",
      );
    } else {
      success = await executeOperation(
        `/api/enums/clear/${values.id_target}`,
        "DELETE",
      );
    }
    if (success) {
      formDelete.resetFields();
      loadWorkspace();
    }
  };

  //колонки основной таблицы значений POS_ENUM
  const columns = [
    { title: "№", dataIndex: "SORT_NUM", key: "SORT_NUM", width: 90 },
    { title: "ID Позиции", dataIndex: "ID_POS", key: "ID_POS", width: 120 },
    {
      title: "Код значения",
      dataIndex: "SHORT_NAME",
      key: "SHORT_NAME",
      width: 150,
      render: (text) => (text ? <Tag color="blue">{text}</Tag> : "---"),
    },
    { title: "Полное наименование", dataIndex: "NAME", key: "NAME" },
    {
      title: "Вещ. число",
      dataIndex: "DOUBLE_VAL",
      key: "DOUBLE_VAL",
      width: 120,
      render: (val) => (val !== null ? val : "---"),
    },
    {
      title: "Цел. число",
      dataIndex: "INT_VAL",
      key: "INT_VAL",
      width: 120,
      render: (val) => (val !== null ? val : "---"),
    },
    {
      title: "Изображение",
      dataIndex: "PIC_VAL",
      key: "PIC_VAL",
      render: (text) => (text ? <Typography.Link href={text} target="_blank">{text}</Typography.Link>  : "---"), 
    },
  ];
//  <Text type="secondary">{text}</Text>
  const dictColumns = [
    {
      title: "ID Класса",
      dataIndex: "ID_CLASSIFIER",
      key: "ID_CLASSIFIER",
      width: 120,
    },
    {
      title: "Код",
      dataIndex: "SHORT_NAME",
      key: "SHORT_NAME",
      width: 180,
      render: (text) => <Tag color="purple">{text}</Tag>,
    },
    {
      title: "Название справочника перечислений",
      dataIndex: "NAME",
      key: "NAME",
    },
    {
      title: "Кол-во элементов",
      dataIndex: "ENUM_COUNT",
      key: "ENUM_COUNT",
      width: 150,
      render: (count) => <Tag color="green">{count} шт.</Tag>,
    },
  ];

  //вкладки панели управления
  const functionTabs = [
    ...(isAdmin
      ? [
          {
            key: "add",
            label: (
              <span>
                <PlusOutlined /> Добавить значение
              </span>
            ),
            children: (
              <Form
                form={formAdd}
                layout="vertical"
                onFinish={handleAdd}
                className="action-form"
              >
                <Form.Item
                  name="id_enum"
                  label="ID Класса перечисления"
                  initialValue={parseInt(workspaceId, 10) || ""}
                  rules={[{ required: true }]}
                >
                  <Input type="number" />
                </Form.Item>
                <Row gutter={16}>
                  <Col span={12}>
                    <Form.Item
                      name="short_name"
                      label="Краткий код (например, BOX)"
                    >
                      <Input />
                    </Form.Item>
                  </Col>
                  <Col span={12}>
                    <Form.Item
                      name="name"
                      label="Полное наименование"
                      rules={[{ required: true }]}
                    >
                      <Input />
                    </Form.Item>
                  </Col>
                </Row>
                <Row gutter={16}>
                  <Col span={8}>
                    <Form.Item name="double_val" label="Вещ. число">
                      <Input type="number" step="0.0001" />
                    </Form.Item>
                  </Col>
                  <Col span={8}>
                    <Form.Item name="int_val" label="Целое число">
                      <Input type="number" />
                    </Form.Item>
                  </Col>
                  <Col span={8}>
                    <Form.Item name="pic_val" label="URL изображения">
                      <Input placeholder="icons/img.jpg" />
                    </Form.Item>
                  </Col>
                </Row>
                <Button type="primary" htmlType="submit">
                  Создать позицию
                </Button>
              </Form>
            ),
          },
          {
            key: "edit",
            label: (
              <span>
                <EditOutlined /> Редактировать
              </span>
            ),
            children: (
              <Form
                form={formEdit}
                layout="vertical"
                onFinish={handleEdit}
                className="action-form"
              >
                <Form.Item
                  name="id_pos"
                  label="ID изменяемой позиции"
                  rules={[{ required: true }]}
                >
                  <Input type="number" />
                </Form.Item>
                <Form.Item
                  name="name"
                  label="Новое полное наименование"
                  rules={[{ required: true }]}
                >
                  <Input />
                </Form.Item>
                <Row gutter={16}>
                  <Col span={8}>
                    <Form.Item name="double_val" label="Новое вещ. число">
                      <Input type="number" step="0.0001" />
                    </Form.Item>
                  </Col>
                  <Col span={8}>
                    <Form.Item name="int_val" label="Новое целое число">
                      <Input type="number" />
                    </Form.Item>
                  </Col>
                  <Col span={8}>
                    <Form.Item name="pic_val" label="Новый путь к картинке">
                      <Input />
                    </Form.Item>
                  </Col>
                </Row>
                <Button type="primary" htmlType="submit">
                  Сохранить изменения
                </Button>
              </Form>
            ),
          },
          {
            key: "swap",
            label: (
              <span>
                <SwapOutlined /> Поменять порядок
              </span>
            ),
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
                      name="id_pos_1"
                      label="ID первой позиции перечисления"
                      rules={[{ required: true }]}
                    >
                      <Input type="number" />
                    </Form.Item>
                  </Col>
                  <Col span={12}>
                    <Form.Item
                      name="id_pos_2"
                      label="ID второй позиции перечисления"
                      rules={[{ required: true }]}
                    >
                      <Input type="number" />
                    </Form.Item>
                  </Col>
                </Row>
                <Button type="primary" htmlType="submit">
                  Обменять местами
                </Button>
              </Form>
            ),
          },
          {
            key: "delete_clear",
            label: (
              <span>
                <DeleteOutlined /> Удаление и очистка
              </span>
            ),
            children: (
              <Form
                form={formDelete}
                layout="vertical"
                onFinish={handleDeleteClear}
                className="action-form"
                initialValues={{ action_type: "single" }}
              >
                <Form.Item name="action_type" label="Режим удаления операции">
                  <Radio.Group>
                    <Radio value="single">
                      Удалить одну позицию перечисления по её ID
                    </Radio>
                    <Radio value="all">
                      Полностью очистить все значения перечисления по ID класса
                      перечислений
                    </Radio>
                  </Radio.Group>
                </Form.Item>
                <Form.Item
                  name="id_target"
                  label="Идентификатор (ID позиции или ID класса в зависимости от режима)"
                  rules={[{ required: true }]}
                >
                  <Input type="number" />
                </Form.Item>
                <Button type="primary" danger htmlType="submit">
                  Выполнить очистку
                </Button>
              </Form>
            ),
          },
        ]
      : []),
    {
      key: "all_dictionaries",
      label: (
        <span>
          <DatabaseOutlined /> Все справочники ({enumDicts.length})
        </span>
      ),
      children: (
        <Table
          dataSource={enumDicts}
          columns={dictColumns}
          rowKey="ID_CLASSIFIER"
          size="small"
          pagination={{ pageSize: 5 }}
        />
      ),
    },
  ];

  return (
    <div className="enums-page-wrapper">
      {/* рабочая область */}
      <div className="workspace-area">
        <Title level={4}>Мониторинг значений перечисления</Title>
        <div className="search-block">
          <div>
            <Text type="secondary" style={{ marginRight: "5px" }}>
              ID справочника перечислений:
            </Text>
            <Input
              value={workspaceId}
              onChange={(e) => setWorkspaceId(e.target.value)}
              onPressEnter={loadWorkspace}
              placeholder="Введите ID класса"
              style={{ width: 250, marginTop: 8 }}
            />
          </div>
          <Button
            type="primary"
            icon={<SearchOutlined />}
            onClick={loadWorkspace}
            loading={loading}
          >
            Загрузить перечисление
          </Button>
        </div>

        {classInfo && (
          <Card
            size="small"
            style={{ marginBottom: 20, background: "#fafafa" }}
          >
            <Descriptions
              title="Информация о справочнике перечислений"
              column={2}
              size="small"
            >
              <Descriptions.Item label="Категория перечисления">
                <b>{classInfo.NAME}</b>
              </Descriptions.Item>
              <Descriptions.Item label="Код">
                <Tag color="blue">{classInfo.SHORT_NAME}</Tag>
              </Descriptions.Item>
            </Descriptions>
          </Card>
        )}

        {/* сводная таблица элементов перечислений */}
        <div style={{ marginTop: 16 }}>
          <Text strong className="enum-table-title">
            Состав справочника перечислений
          </Text>
          <Table
            dataSource={enumItems}
            columns={columns}
            rowKey="ID_POS"
            size="small"
            pagination={{ pageSize: 5 }}
            loading={loading}
          />
        </div>
      </div>

      {/* функции */}
      <div className="functions-area">
        <Title level={4}>Операции с перечислениями</Title>
        <Tabs defaultActiveKey={isAdmin ? "add" : "all_dictionaries"} onChange={clearSuccess} items={functionTabs} />
      </div>
    </div>
  );
};

export default EnumsPage;
