import React, { useState, useEffect } from 'react';
import { 
  Typography, Input, Button, Tabs, 
  Form, message, Table, Radio, Row, Col, 
  Descriptions, Card, Tag, Alert 
} from 'antd';
import { 
  SearchOutlined, SettingOutlined, 
  PlusOutlined, LinkOutlined, CopyOutlined, 
  SwapOutlined, DeleteOutlined, DatabaseOutlined,
  AppstoreAddOutlined, ClusterOutlined, FolderOutlined
} from '@ant-design/icons';
import { useSuccessToast } from '../../shared/success-notice.js';
import './ParamsPage.css';

const { Title, Text } = Typography;

const ParamsPage = ({ auth }) => {
  const [prepareSuccess, clearSuccess] = useSuccessToast();
  const isAdmin = auth.role === "admin";

  const [workspaceId, setWorkspaceId] = useState(() => sessionStorage.getItem('savedParamClassId') || '0');
  const [classInfo, setClassInfo] = useState(null);
  const [parameters, setParameters] = useState([]);
  const [paramClasses, setParamClasses] = useState([]);
  const [globalParams, setGlobalParams] = useState([]);
  const [loading, setLoading] = useState(false);
  const [aggregateId, setAggregateId] = useState('');
  const [aggregateComponents, setAggregateComponents] = useState([]);
  const [loadingAgg, setLoadingAgg] = useState(false);

  
  const [formCreate] = Form.useForm();
  const [formBind] = Form.useForm();
  const [formInherit] = Form.useForm();
  const [formSwap] = Form.useForm();
  const [formDelete] = Form.useForm();
  const [formAggAdd] = Form.useForm();

  useEffect(() => {
    sessionStorage.setItem('savedParamClassId', workspaceId);
  }, [workspaceId]);

  useEffect(() => {
    if (workspaceId) loadWorkspace();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  const executeOperation = async (url, method, data) => {
    const showSuccess = prepareSuccess();
    try {
      const cleanedData = data 
        ? Object.fromEntries(Object.entries(data).map(([k, v]) => [k, v === '' ? null : v]))
        : null;

      const response = await fetch(url, {
        method: method,
        headers: { 'Content-Type': 'application/json' },
        body: cleanedData ? JSON.stringify(cleanedData) : null,
      });
      const result = await response.json();
      
      if (result.success) {
        showSuccess(result.message || 'Операция успешно выполнена');
        return true;
      } else {
        message.error(result.error);
        return false;
      }
    } catch (err) {
      message.error('Ошибка соединения с сервером');
      return false;
    }
  };

  //загрузка параметров для класса
  const loadWorkspace = async () => {
    const targetId = !workspaceId || isNaN(workspaceId) ? 0 : parseInt(workspaceId, 10);

    setLoading(true);
    try {
      //получаем информацию о классе
      const infoRes = await fetch(`/api/classes/info/${targetId}`);
      const infoData = await infoRes.json();
      if (infoData.success) setClassInfo(infoData.data); else setClassInfo(null);

      //получаем шаблон характеристик класса
      if (targetId === 0) {
        setParameters([]);
      } else {
        const paramRes = await fetch(`/api/parameters/class/${targetId}`);
        const paramData = await paramRes.json();
        setParameters(paramData.success ? paramData.data : []);
      }

      const classesRes = await fetch('/api/parameters/classes');
      const classesData = await classesRes.json();
      if (classesData.success) setParamClasses(classesData.data); else setParamClasses([]);

      const globalRes = await fetch('/api/parameters/global');
      const globalData = await globalRes.json();
      if (globalData.success) setGlobalParams(globalData.data); else setGlobalParams([]);

    } catch (e) {
      message.error('Ошибка сбора данных параметров класса');
    }
    setLoading(false);
  };

  const handleCreate = async (values) => {
    const success = await executeOperation('/api/parameters/global', 'POST', values);
    if (success) {
      formCreate.resetFields();
      loadWorkspace();
    }
  };

  const handleBind = async (values) => {
    const success = await executeOperation('/api/parameters/bind', 'POST', values);
    if (success) {
      formBind.resetFields(['id_param', 'min_val', 'max_val']); // ID класса оставляем для удобства
      loadWorkspace();
    }
  };

  const handleInherit = async (values) => {
    const success = await executeOperation('/api/parameters/inherit', 'POST', values);
    if (success) {
      formInherit.resetFields();
      loadWorkspace();
    }
  };

  const handleSwap = async (values) => {
    const success = await executeOperation('/api/parameters/swap', 'PUT', values);
    if (success) {
      formSwap.resetFields(['id_param_1', 'id_param_2']);
      loadWorkspace();
    }
  };

  const handleDelete = async (values) => {
    //в зависимости от выбранного radio (action_type)
    const success = await executeOperation('/api/parameters/delete', 'DELETE', values);
    if (success) {
      formDelete.resetFields(['id_param']);
      loadWorkspace();
    }
  };

  // загрузка агрегата
  const loadAggregate = async () => {
    const targetAggId = parseInt(aggregateId, 10);
    if (!targetAggId || isNaN(targetAggId)) {
      message.warning('Введите корректный ID агрегата');
      return;
    }
    setLoadingAgg(true);
    try {
      const res = await fetch(`/api/parameters/aggregate/${targetAggId}`);
      const data = await res.json();
      if (data.success) {
          setAggregateComponents(data.data);
      } else {
          setAggregateComponents([]);
      }
    } catch (e) {
      message.error('Ошибка загрузки состава агрегата');
    }
    setLoadingAgg(false);
  };

  // добавления в агрегат
  const handleAggAdd = async (values) => {
    const success = await executeOperation('/api/parameters/aggregate', 'POST', values);
    if (success) {
      formAggAdd.resetFields(['id_child']);
      //если у нас открыт этот же агрегат — обновляем его
      if (values.id_aggregate.toString() === aggregateId.toString()) {
          loadAggregate();
      }
    }
  };

  // колонки таблицы параметров
  const columns = [
    { title: 'Порядок', dataIndex: 'Порядок', key: 'Порядок', width: 90 },
    { title: 'ID', dataIndex: 'ID_Параметра', key: 'ID_Параметра', width: 100 },
    { title: 'Код', dataIndex: 'Код', key: 'Код', width: 120, render: (t) => <Tag color="blue">{t}</Tag> },
    { 
      title: 'Название характеристики', 
      dataIndex: 'Название_Характеристики', 
      key: 'Название_Характеристики',
      render: (text, rec) => (
        <div style={{ paddingLeft: rec.ID_Родителя ? '20px' : '0px' }}>
          {rec.ID_Родителя ? (
            <span>
              <Text type="secondary" style={{ marginRight: 6 }}>└</Text>
              {text}
            </span>
          ) : (
            <Text strong>{text}</Text>
          )}
          
          {rec.ID_Родителя && (
            <Tag color="orange" style={{ marginLeft: '10px', fontSize: '11px' }}>
              внутри: {rec.Название_Родителя} (ID: {rec.ID_Родителя})
            </Tag>
          )}
        </div>
      )
    },
    { title: 'Тип (ID)', dataIndex: 'Тип_Данных', key: 'Тип_Данных', render: (t, rec) => `${t} (${rec.ID_Типа})` },
    { title: 'ЕИ', dataIndex: 'Единица_Измерения', key: 'Единица_Измерения', width: 80 },
    { title: 'Min/Max', key: 'limits', render: (_, rec) => `${rec.Мин_Значение ?? '---'} / ${rec.Макс_Значение ?? '---'}` },
  ];

  const paramClassColumns = [
    { title: 'ID Класса', dataIndex: 'ID_CLASSIFIER', key: 'ID_CLASSIFIER', width: 120 },
    { title: 'Код', dataIndex: 'SHORT_NAME', key: 'SHORT_NAME', width: 180, render: (text) => <Tag color="purple">{text}</Tag> },
    { title: 'Название класса', dataIndex: 'NAME', key: 'NAME' },
    { title: 'Кол-во характеристик', dataIndex: 'PARAM_COUNT', key: 'PARAM_COUNT', width: 170, render: (count) => <Tag color="green">{count} шт.</Tag> },
  ];

  const aggColumns = [
    { title: 'Порядок', dataIndex: 'Порядок', key: 'Порядок', width: 90 },
    { title: 'ID Компонента', dataIndex: 'ID_Компонента', key: 'ID_Компонента', width: 120 },
    { title: 'Код', dataIndex: 'Код', key: 'Код', render: (t) => <Tag color="orange">{t}</Tag> },
    { title: 'Название компонента', dataIndex: 'Название_Компонента', key: 'Название_Компонента' },
    { title: 'Тип (ID)', dataIndex: 'Тип_Данных', key: 'Тип_Данных', render: (t, rec) => `${t} (${rec.ID_Типа})` },
    { title: 'ЕИ', dataIndex: 'Единица_Измерения', key: 'Единица_Измерения' },
  ];

  const globalParamColumns = [
    { title: 'ID', dataIndex: 'ID_PARAM', key: 'ID_PARAM', width: 80 },
    { title: 'Код', dataIndex: 'SHORT_NAME', key: 'SHORT_NAME', width: 120, render: (t) => <Tag color="blue">{t}</Tag> },
    { title: 'Название параметра', dataIndex: 'NAME', key: 'NAME' },
    { title: 'Тип данных', dataIndex: 'TYPE_NAME', key: 'TYPE_NAME', render: (t, rec) => `${t} (ID: ${rec.ID_TYPE})` },
    { title: 'Единица измерения', dataIndex: 'UM_NAME', key: 'UM_NAME', width: 150, render: (t) => t || '---' },
  ];

  const workspaceTabs = [
    {
      key: 'current_class_params',
      label: <span><SettingOutlined /> Параметры текущего класса ({parameters.length})</span>,
      children: <Table dataSource={parameters} columns={columns} rowKey="ID_Параметра" size="small" pagination={{ pageSize: 8 }} loading={loading} />
    },
    {
      key: 'all_param_classes',
      label: <span><FolderOutlined /> Все классы с параметрами ({paramClasses.length})</span>,
      children: <Table dataSource={paramClasses} columns={paramClassColumns} rowKey="ID_CLASSIFIER" size="small" pagination={{ pageSize: 8 }} loading={loading} />
    },
    {
      key: 'aggregate_view',
      label: <span><ClusterOutlined /> Состав агрегата</span>,
      children: (
        <div>
          <div style={{ display: 'flex', gap: '16px', marginBottom: '16px' }}>
            <Input 
              placeholder="ID параметра-агрегата" 
              value={aggregateId} 
              onChange={e => setAggregateId(e.target.value)}
              onPressEnter={loadAggregate}
              style={{ width: 250 }}
            />
            <Button type="primary" onClick={loadAggregate} loading={loadingAgg}>
              Загрузить состав
            </Button>
          </div>
          <Table 
            dataSource={aggregateComponents} 
            columns={aggColumns} 
            rowKey="ID_Компонента" 
            size="small" 
            pagination={{ pageSize: 8 }} 
            loading={loadingAgg} 
          />
        </div>
      )
    },
    {
      key: 'all_global_params',
      label: <span><DatabaseOutlined /> Глобальный справочник ({globalParams.length})</span>,
      children: <Table dataSource={globalParams} columns={globalParamColumns} rowKey="ID_PARAM" size="small" pagination={{ pageSize: 8 }} loading={loading} />
    }
  ];

  // функции
  const functionTabs = [
    {
      key: 'create',
      label: <span><PlusOutlined /> Создать параметр</span>,
      children: (
        <Form form={formCreate} layout="vertical" onFinish={handleCreate} className="action-form">
          <Alert title="Создает параметр в глобальном справочнике без привязки к изделиям" type="info" showIcon style={{ marginBottom: 16 }} />
          <Row gutter={16}>
            <Col span={12}><Form.Item name="short_name" label="Код параметра" rules={[{ required: true }]}><Input /></Form.Item></Col>
            <Col span={12}><Form.Item name="name" label="Название параметра" rules={[{ required: true }]}><Input /></Form.Item></Col>
          </Row>
          <Row gutter={16}>
            <Col span={12}><Form.Item name="id_um" label="ID Единицы измерения (пусто, если нет)"><Input type="number" /></Form.Item></Col>
            <Col span={12}><Form.Item name="id_type" label="ID Типа данных (или класса перечислений)" rules={[{ required: true }]}><Input type="number" /></Form.Item></Col>
          </Row>
          <Button type="primary" htmlType="submit">Создать параметр</Button>
        </Form>
      )
    },
    {
      key: 'bind',
      label: <span><LinkOutlined /> Привязать к классу</span>,
      children: (
        <Form form={formBind} layout="vertical" onFinish={handleBind} className="action-form" initialValues={{ id_class: workspaceId }}>
          <Alert title="Привязывает параметр к шаблону класса и инициализирует пустые значения у существующих товаров" type="success" showIcon style={{ marginBottom: 16 }} />
          <Row gutter={16}>
            <Col span={12}><Form.Item name="id_class" label="ID Класса изделий" rules={[{ required: true }]}><Input type="number" /></Form.Item></Col>
            <Col span={12}><Form.Item name="id_param" label="ID Параметра из справочника" rules={[{ required: true }]}><Input type="number" /></Form.Item></Col>
          </Row>
          <Row gutter={16}>
            <Col span={12}><Form.Item name="min_val" label="Минимальное значение (для чисел)"><Input type="number" step="0.0001" /></Form.Item></Col>
            <Col span={12}><Form.Item name="max_val" label="Максимальное значение (для чисел)"><Input type="number" step="0.0001" /></Form.Item></Col>
          </Row>
          <Button type="primary" htmlType="submit">Привязать параметр</Button>
        </Form>
      )
    },
    {
      key: 'inherit',
      label: <span><CopyOutlined /> Наследовать параметр</span>,
      children: (
        <Form form={formInherit} layout="vertical" onFinish={handleInherit} className="action-form" initialValues={{ child_class_id: workspaceId }}>
          <Alert title="Копирует шаблон параметров от родительского класса к классу-потомку" type="info" showIcon style={{ marginBottom: 16 }} />
          <Row gutter={16}>
            <Col span={12}><Form.Item name="parent_class_id" label="ID Класса-родителя" rules={[{ required: true }]}><Input type="number" /></Form.Item></Col>
            <Col span={12}><Form.Item name="child_class_id" label="ID Класса-потомка" rules={[{ required: true }]}><Input type="number" /></Form.Item></Col>
          </Row>
          <Button type="primary" htmlType="submit">Выполнить копирование шаблона</Button>
        </Form>
      )
    },
    {
      key: 'swap',
      label: <span><SwapOutlined /> Изменить порядок вывода</span>,
      children: (
        <Form form={formSwap} layout="vertical" onFinish={handleSwap} className="action-form" initialValues={{ id_class: workspaceId }}>
          <Form.Item name="id_class" label="ID Класса" rules={[{ required: true }]}><Input type="number" /></Form.Item>
          <Row gutter={16}>
            <Col span={12}><Form.Item name="id_param_1" label="ID Первого параметра" rules={[{ required: true }]}><Input type="number" /></Form.Item></Col>
            <Col span={12}><Form.Item name="id_param_2" label="ID Второго параметра" rules={[{ required: true }]}><Input type="number" /></Form.Item></Col>
          </Row>
          <Button type="primary" htmlType="submit">Обменять местами</Button>
        </Form>
      )
    },
    {
      key: 'delete',
      label: <span><DeleteOutlined /> Удаление</span>,
      children: (
        <Form form={formDelete} layout="vertical" onFinish={handleDelete} className="action-form" initialValues={{ action_type: 'safe_unbind', id_class: workspaceId }}>
          <Form.Item name="action_type" label="Тип удаления:">
            <Radio.Group style={{ display: 'flex', flexDirection: 'column', gap: '8px' }}>
              <Radio value="safe_unbind"><b>Безопасная отвязка параметра от класса</b> (ошибка, если в классе есть товары)</Radio>
              <Radio value="cascade_unbind"><b>Каскадное удаление параметра у класса</b> (Удалит значения у всех товаров в классе)</Radio>
              <Radio value="global_delete"><b>Глобальное удаление параметра из справочника БД</b> (ошибка, если он где-то используется)</Radio>
            </Radio.Group>
          </Form.Item>
          <Row gutter={16}>
            <Col span={16}><Form.Item name="id_class" label="ID Класса (оставьте пустым для глобал. удаления)"><Input type="number" /></Form.Item></Col>
            <Col span={16}><Form.Item name="id_param" label="ID Параметра" rules={[{ required: true }]}><Input type="number" /></Form.Item></Col>
          </Row>
           {/* <Row gutter={16}>
            
          </Row> */}
          <Button type="primary" danger htmlType="submit">Выполнить операцию</Button>
        </Form>
      )
    },
    {
      key: 'aggregate_add',
      label: <span><AppstoreAddOutlined /> Вложить в агрегат</span>,
      children: (
        <Form form={formAggAdd} layout="vertical" onFinish={handleAggAdd} className="action-form" initialValues={{ id_aggregate: aggregateId }}>
          <Alert title="Добавляет существующий параметр в качестве компонента в состав параметра-агрегата" type="info" showIcon style={{ marginBottom: 16 }} />
          <Row gutter={16}>
            <Col span={12}><Form.Item name="id_aggregate" label="ID Агрегата (Родителя)" rules={[{ required: true }]}><Input type="number" /></Form.Item></Col>
            <Col span={12}><Form.Item name="id_child" label="ID Компонента (Потомка)" rules={[{ required: true }]}><Input type="number" /></Form.Item></Col>
          </Row>
          <Button type="primary" htmlType="submit">Вложить параметр</Button>
        </Form>
      )
    }
  ];

  return (
    <div className="parameters-page-wrapper">
      {/* рабочая область */}
      <div className="workspace-area">
        <Title level={4}>Шаблон параметров класса</Title>
        <div className="search-block">
          <div>
            <Text type="secondary" style={{marginRight: "5px"}}>ID класса:</Text>
            <Input 
              value={workspaceId} 
              onChange={e => setWorkspaceId(e.target.value)} 
              onPressEnter={loadWorkspace}
              placeholder="Введите ID класса (например, 5)" 
              style={{ width: 250, marginTop: 8 }}
            />
          </div>
          <Button type="primary" icon={<SearchOutlined />} onClick={loadWorkspace} loading={loading}>
            Загрузить шаблон
          </Button>
        </div>

        {classInfo && (
          <Card size="small" style={{ marginBottom: 20, background: '#fafafa' }}>
            <Descriptions title="Информация о классе" column={2} size="small">
              <Descriptions.Item label="Класс"><b>{classInfo.NAME}</b></Descriptions.Item>
              <Descriptions.Item label="Код"><Tag color="blue">{classInfo.SHORT_NAME}</Tag></Descriptions.Item>
            </Descriptions>
          </Card>
        )}

        <div style={{ marginTop: 20 }}>
          <Tabs defaultActiveKey="current_class_params" onChange={clearSuccess} items={workspaceTabs} type="card" />
        </div>
      </div>

      {/* функции */}
      {isAdmin && 
        <div className="functions-area">
          <Title level={4}>Операции с параметрами</Title>
          <Tabs defaultActiveKey="bind" onChange={clearSuccess} items={functionTabs} />
        </div>
      }
    </div>
  );
};

export default ParamsPage;
