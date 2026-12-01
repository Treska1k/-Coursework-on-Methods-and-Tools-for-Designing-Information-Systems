import React, { useState, useEffect } from 'react';
import { 
  Typography, Input, Button, Tabs, 
  Form, message, Table, Breadcrumb, 
  Row, Col, Descriptions, Card, Tag, Alert
} from 'antd';
import { 
  SearchOutlined, FolderOutlined, 
  PlusOutlined, EditOutlined, ArrowRightOutlined, 
  DeleteOutlined, FormOutlined, ImportOutlined
} from '@ant-design/icons';
import { useSuccessToast } from '../../shared/success-notice.js';
import './ProductsPage.css';

const { Title, Text } = Typography;

const ProductsPage = () => {
  const [prepareSuccess, clearSuccess] = useSuccessToast();
  const [workspaceId, setWorkspaceId] = useState(() => sessionStorage.getItem('savedProductId') || '');
  const [productInfo, setProductInfo] = useState(null);
  const [parents, setParents] = useState([]);
  const [parameters, setParameters] = useState([]);
  const [loading, setLoading] = useState(false);
  const [classProducts, setClassProducts] = useState([]);
  const [loadingSearch, setLoadingSearch] = useState(false);

  const [formAdd] = Form.useForm();
  const [formMove] = Form.useForm();
  const [formDelete] = Form.useForm();
  const [formInit] = Form.useForm();
  const [formSetParam] = Form.useForm();
   const [formSearchClass] = Form.useForm();

  useEffect(() => {
    sessionStorage.setItem('savedProductId', workspaceId);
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


  const loadWorkspace = async () => {
    const targetId = parseInt(workspaceId, 10);
    if (!targetId || isNaN(targetId)) {
      message.warning('Введите корректный ID изделия');
      return;
    }
    
    setLoading(true);
    try {
      //базовая информация об изделии
      const infoRes = await fetch(`/api/products/info/${targetId}`);
      const infoData = await infoRes.json();
      if (infoData.success) {
          setProductInfo(infoData.data);
      } else {
          setProductInfo(null);
          setParents([]);
          setParameters([]);
          setLoading(false);
          return; 
      }

      //путь к изделию (GET_PRODUCT_PARENTS)
      const pRes = await fetch(`/api/products/parents/${targetId}`);
      const pData = await pRes.json();
      if (pData.success) setParents(pData.data);

      //заполненные характеристики (GET_PRODUCT_PARAMS)
      const paramRes = await fetch(`/api/products/parameters/${targetId}`);
      const paramData = await paramRes.json();
      if (paramData.success) setParameters(paramData.data);

    } catch (e) {
      message.error('Ошибка сбора данных об изделии');
    }
    setLoading(false);
  };


  const handleAdd = async (values) => {
    const success = await executeOperation('/api/products', 'POST', values);
    if (success) formAdd.resetFields();
  };

  const handleMove = async (values) => {
    const success = await executeOperation('/api/products/move', 'PUT', values);
    if (success) {
      formMove.resetFields();
      if (values.id_product.toString() === workspaceId.toString()) loadWorkspace();
    }
  };

  const handleDelete = async (values) => {
    const success = await executeOperation(`/api/products/${values.id_product}`, 'DELETE');
    if (success) {
      formDelete.resetFields();
      if (values.id_product.toString() === workspaceId.toString()) {
        setWorkspaceId('');
        setProductInfo(null);
      }
    }
  };

  const handleInit = async (values) => {
    const success = await executeOperation('/api/products/init_params', 'POST', values);
    if (success) {
      formInit.resetFields(['id_product']);
      if (values.id_product.toString() === workspaceId.toString()) loadWorkspace();
    }
  };

  const handleSetParam = async (values) => {
    const success = await executeOperation('/api/products/set_param', 'PUT', values);
    if (success) {
      formSetParam.resetFields(['val_int', 'val_double', 'val_str', 'id_enum_pos']);
      if (values.id_product.toString() === workspaceId.toString()) loadWorkspace();
    }
  };

  const handleSearchByClass = async (values) => {
    setLoadingSearch(true);
    try {
      const res = await fetch(`/api/products/by_class/${values.id_class}`);
      const data = await res.json();
      if (data.success) {
        setClassProducts(data.data);
        if (data.data.length === 0) message.info('В данном классе и его подклассах нет изделий');
      } else {
        message.error(data.error);
      }
    } catch (e) {
      message.error('Ошибка поиска');
    }
    setLoadingSearch(false);
  };

  //колонки для результатов поиска по классу
  const searchColumns = [
    { title: 'ID', dataIndex: 'ID_PRODUCT', key: 'ID_PRODUCT', width: 80 },
    { title: 'Артикул', dataIndex: 'ARTICLE', key: 'ARTICLE', width: 150, render: (t) => <Tag color="blue">{t}</Tag> },
    { title: 'Наименование', dataIndex: 'PRODUCT_NAME', key: 'PRODUCT_NAME' },
    { title: 'Класс', dataIndex: 'CLASS_NAME', key: 'CLASS_NAME', render: (c, id) => `${c} (ID: ${id.ID_CLASSIFIER})` },
  ];

  //колонки для характеристик товара
  const paramColumns = [
    { title: 'Порядок', dataIndex: 'Порядок', key: 'Порядок', width: 90 },
    { title: 'ID параметра', dataIndex: 'ID_Параметра', key: 'ID_Параметра', width: 150 },
    { title: 'Характеристика', dataIndex: 'Характеристика', key: 'Характеристика' },
    { title: 'Значение', dataIndex: 'Значение', key: 'Значение', render: (t) => <Text strong>{t}</Text> },
    { title: 'ЕИ', dataIndex: 'Единица_Измерения', key: 'Единица_Измерения', width: 100 },
    { title: 'Примечание', dataIndex: 'Примечание', key: 'Примечание' },
  ];

  const functionTabs = [
    {
      key: 'add', label: <span><PlusOutlined /> Создать изделие</span>,
      children: (
        <Form form={formAdd} layout="vertical" onFinish={handleAdd} className="action-form">
          <Row gutter={16}>
            <Col span={12}><Form.Item name="id_class" label="ID класса изделия" rules={[{ required: true }]}><Input type="number" /></Form.Item></Col>
            <Col span={12}><Form.Item name="id_um" label="ID ЕИ количества (пусто для ЕИ класса)"><Input type="number" /></Form.Item></Col>
          </Row>
          <Form.Item name="article" label="Артикул" rules={[{ required: true }]}><Input /></Form.Item>
          <Form.Item name="name" label="Полное наименование изделия" rules={[{ required: true }]}><Input /></Form.Item>
          <Button type="primary" htmlType="submit">Зарегистрировать изделие</Button>
        </Form>
      )
    },
    {
      key: 'init', label: <span><ImportOutlined /> Инициализировать параметры</span>,
      children: (
        <Form form={formInit} layout="vertical" onFinish={handleInit} className="action-form" initialValues={{ id_product: workspaceId }}>
          <Alert title="Создаст пустые ячейки характеристик для товара на основе шаблона его класса." type="info" showIcon style={{ marginBottom: 16 }} />
          <Form.Item name="id_product" label="ID Изделия" rules={[{ required: true }]}><Input type="number" /></Form.Item>
          <Button type="primary" htmlType="submit">Выполнить инициализацию</Button>
        </Form>
      )
    },
    {
      key: 'set_param', label: <span><FormOutlined /> Заполнить характеристику</span>,
      children: (
        <Form form={formSetParam} layout="vertical" onFinish={handleSetParam} className="action-form" initialValues={{ id_product: workspaceId }}>
          <Alert title="ВНИМАНИЕ: Заполняйте только ОДНО поле значения (остальные оставьте пустыми)!" type="warning" showIcon className="parameter-warning" />
          <Row gutter={16}>
            <Col span={12}><Form.Item name="id_product" label="ID Изделия" rules={[{ required: true }]}><Input type="number" /></Form.Item></Col>
            <Col span={12}><Form.Item name="id_param" label="ID Параметра" rules={[{ required: true }]}><Input type="number" /></Form.Item></Col>
          </Row>
          <Row gutter={16}>
            <Col span={12}><Form.Item name="val_int" label="Целое число"><Input type="number" /></Form.Item></Col>
            <Col span={12}><Form.Item name="val_double" label="Вещественное число"><Input type="number" step="0.0001" /></Form.Item></Col>
          </Row>
          <Row gutter={16}>
            <Col span={12}><Form.Item name="val_str" label="Текст"><Input /></Form.Item></Col>
            <Col span={12}><Form.Item name="id_enum_pos" label="ID Позиции перечисления"><Input type="number" /></Form.Item></Col>
          </Row>
          <Button type="primary" htmlType="submit">Записать значение</Button>
        </Form>
      )
    },
    {
      key: 'move', label: <span><ArrowRightOutlined /> Переместить</span>,
      children: (
        <Form form={formMove} layout="vertical" onFinish={handleMove} className="action-form" initialValues={{ id_product: workspaceId }}>
          <Form.Item name="id_product" label="ID перемещаемого изделия" rules={[{ required: true }]}><Input type="number" /></Form.Item>
          <Form.Item name="new_class_id" label="ID нового терминального класса" rules={[{ required: true }]}><Input type="number" /></Form.Item>
          <Button type="primary" htmlType="submit">Переместить изделие</Button>
        </Form>
      )
    },
    {
      key: 'delete', label: <span><DeleteOutlined /> Удалить</span>,
      children: (
        <Form form={formDelete} layout="vertical" onFinish={handleDelete} className="action-form" initialValues={{ id_product: workspaceId }}>
          <Alert
            title="При удалении изделия удаляются значения его характеристик."
            description="Сервер блокирует удаление исторической версии, базы существующей модификации или изделия, используемого как компонент в спецификации."
            type="warning"
            showIcon
            style={{ marginBottom: 16 }}
          />
          <Form.Item name="id_product" label="ID удаляемого изделия" rules={[{ required: true }]}><Input type="number" /></Form.Item>
          <Button type="primary" danger htmlType="submit">Удалить изделие навсегда</Button>
        </Form>
      )
    },
    {
      key: 'search_class', 
      label: <span><SearchOutlined /> Поиск по классу</span>,
      children: (
        <div style={{ maxWidth: '100%' }}>
          <Alert title="Выводит список всех изделий, принадлежащих указанному классу или любым его потомкам." type="info" showIcon style={{ marginBottom: 16, maxWidth: 650 }} />
          <Form form={formSearchClass} layout="inline" onFinish={handleSearchByClass} style={{ marginBottom: 16 }}>
            <Form.Item name="id_class" rules={[{ required: true }]}>
              <Input type="number" placeholder="Введите ID класса" style={{ width: 220 }} />
            </Form.Item>
            <Button type="primary" htmlType="submit" loading={loadingSearch}>Найти все изделия ветки</Button>
          </Form>
          
          {/* появится только если есть результаты */}
          {classProducts.length > 0 && (
            <Table 
              dataSource={classProducts} 
              columns={searchColumns} 
              rowKey="ID_PRODUCT" 
              size="small" 
              pagination={{ pageSize: 5 }} 
            />
          )}
        </div>
      )
    }
  ];

  return (
    <div className="products-page-wrapper">
      {/* рабочая область */}
      <div className="workspace-area">
        <Title level={4}>Карточка изделия</Title>
        <div className="search-block">
          <div>
            <Text type="secondary" style={{marginRight: "5px"}}>ID изделия:</Text>
            <Input 
              value={workspaceId} 
              onChange={e => setWorkspaceId(e.target.value)} 
              onPressEnter={loadWorkspace}
              placeholder="Введите ID (например, 1)" 
              style={{ width: 250, marginTop: 8 }}
            />
          </div>
          <Button type="primary" icon={<SearchOutlined />} onClick={loadWorkspace} loading={loading}>
            Загрузить данные
          </Button>
        </div>

        {productInfo && (
          <Card
            size="small"
            style={{ marginBottom: 20, background: '#fafafa' }}
          >
            <Descriptions title="Информация об изделии" column={3} size="small">
              <Descriptions.Item label="Наименование"><b>{productInfo.NAME}</b></Descriptions.Item>
              <Descriptions.Item label="Артикул"><Tag color="blue">{productInfo.ARTICLE}</Tag></Descriptions.Item>
              <Descriptions.Item label="ЕИ количества (ID)"><Tag color="default">{productInfo.UM_NAME} ({productInfo.ID_UM})</Tag></Descriptions.Item>
            </Descriptions>
          </Card>
        )}



        {parents.length > 0 && (
            <div style={{ marginBottom: 24 }}>
                <Text strong>Путь в классификаторе:</Text>
                <Breadcrumb 
                style={{ marginTop: 8, padding: '12px 16px', background: '#fafafa', borderRadius: 6 }}
                items={[
                    ...parents.map((p) => ({
                        key: p.ID_CLASSIFIER,
                        title: (<><FolderOutlined /> {p.NAME}</>),
                    })),
                    {
                        key: 'current',
                        title: <b>{productInfo?.NAME}</b>,
                    }
                ]}
                />
            </div>
        )}

        {/* Таблица заполненных характеристик */}
        {productInfo && (
          <div style={{ marginTop: 24 }}>
            <Text strong>Заполненные характеристики изделия</Text>
            <Table 
              dataSource={parameters} 
              columns={paramColumns} 
              rowKey="ID_Параметра"
              size="small" 
              pagination={{ pageSize: 10 }} 
              style={{ marginTop: 12 }}
              loading={loading}
            />
          </div>
        )}
      </div>

      {/* ПАНЕЛЬ ФУНКЦИЙ */}
      <div className="functions-area">
        <Title level={4}>Операции с изделиями</Title>
        <Tabs defaultActiveKey="add" onChange={clearSuccess} items={functionTabs} />
      </div>
    </div>
  );
};

export default ProductsPage;
