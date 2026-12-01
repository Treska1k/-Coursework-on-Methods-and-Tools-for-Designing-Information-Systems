import React, { useState, useEffect } from 'react';
import { 
  Typography, Input, Button, Tabs, 
  Form, message, Table, Row, Col, 
  Tag, Alert
} from 'antd';
import { 
  SearchOutlined, DatabaseOutlined, 
  PlusOutlined, DeleteOutlined 
} from '@ant-design/icons';
import { useSuccessToast } from '../../shared/success-notice.js';
import './UMPage.css';

const { Title, Text } = Typography;

const UMPage = ({ auth }) => {
  const [prepareSuccess, clearSuccess] = useSuccessToast();
  const isAdmin = auth.role === "admin";

  const [workspaceId, setWorkspaceId] = useState(() => sessionStorage.getItem('savedUnitId') || '');
  const [units, setUnits] = useState([]);
  const [conversionRule, setConversionRule] = useState(null);
  const [loading, setLoading] = useState(false);

  const [formAdd] = Form.useForm();
  const [formDelete] = Form.useForm();

  //сохраняем ID в sessionStorage
  useEffect(() => {
    sessionStorage.setItem('savedUnitId', workspaceId);
  }, [workspaceId]);

  useEffect(() => {
    loadWorkspace();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  const executeOperation = async (url, method, data) => {
    const showSuccess = prepareSuccess();
    try {
      //пустые строки превращаем в null для БД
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

  //загрузка таблицы и правила конвертации
  const loadWorkspace = async () => {
    setLoading(true);
    try {
      //получаем список всех единиц измерения
      const resUnits = await fetch('/api/units');
      const dataUnits = await resUnits.json();
      if (dataUnits.success) setUnits(dataUnits.data);

      //усли указан ID, получаем правило конвертации (GET_UM_CONVERSION)
      if (workspaceId && !isNaN(workspaceId)) {
        const resConv = await fetch(`/api/units/conversion/${workspaceId}`);
        const dataConv = await resConv.json();
        if (dataConv.success) {
          setConversionRule(dataConv.data);
        } else {
          setConversionRule(null);
        }
      } else {
        setConversionRule(null);
      }
    } catch (e) {
      message.error('Ошибка при загрузке данных единиц измерения');
    }
    setLoading(false);
  };

 
  const handleAdd = async (values) => {
    const success = await executeOperation('/api/units', 'POST', values);
    if (success) {
      formAdd.resetFields();
      loadWorkspace();
    }
  };

  const handleDelete = async (values) => {
    const success = await executeOperation(`/api/units/${values.id_um}`, 'DELETE');
    if (success) {
      formDelete.resetFields();
      loadWorkspace();
      if (values.id_um.toString() === workspaceId.toString()) {
        setWorkspaceId('');
        setConversionRule(null);
      }
    }
  };

  // колоноки для таблицы ЕИ
  const columns = [
    { title: 'ID', dataIndex: 'ID_UM', key: 'ID_UM', width: 80 },
    { title: 'Код', dataIndex: 'CODE', key: 'CODE', width: 120, render: (text) => <Tag color="blue">{text}</Tag> },
    { title: 'Краткое наименование', dataIndex: 'SHORT_NAME', key: 'SHORT_NAME', width: 180 },
    { title: 'Полное наименование', dataIndex: 'NAME', key: 'NAME' },
    { title: 'Базовая ЕИ (ID)', dataIndex: 'BASE_UM_ID', key: 'BASE_UM_ID', width: 150 },
    { title: 'Множитель', dataIndex: 'MULTIPLIER', key: 'MULTIPLIER', width: 120 },
  ];

  //функции 
  const functionTabs = [
    {
      key: 'add', 
      label: <span><PlusOutlined /> Добавить ЕИ</span>,
      children: (
        <Form form={formAdd} layout="vertical" onFinish={handleAdd} className="action-form">
          <Row gutter={16}>
            <Col span={12}>
              <Form.Item name="code" label="Международный код ЕИ" rules={[{ required: true }]}>
                <Input />
              </Form.Item>
            </Col>
            <Col span={12}>
              <Form.Item name="short_name" label="Краткое обозначение (шт, кг)" rules={[{ required: true }]}>
                <Input />
              </Form.Item>
            </Col>
          </Row>
          <Form.Item name="name" label="Полное наименование" rules={[{ required: true }]}>
            <Input />
          </Form.Item>
          <Row gutter={16}>
            <Col span={12}>
              <Form.Item name="base_um_id" label="ID Базовой ЕИ (пусто, если базовая)">
                <Input type="number" />
              </Form.Item>
            </Col>
            <Col span={12}>
              <Form.Item name="multiplier" label="Множитель (по умолчанию 1.0)">
                <Input type="number" step="0.0001" />
              </Form.Item>
            </Col>
          </Row>
          <Button type="primary" htmlType="submit">Создать ЕИ</Button>
        </Form>
      )
    },
    {
      key: 'delete', 
      label: <span><DeleteOutlined /> Удалить ЕИ</span>,
      children: (
        <Form form={formDelete} layout="vertical" onFinish={handleDelete} className="action-form">
          <Alert 
            title="Внимание" 
            description="Единицу измерения нельзя удалить, если она используется в справочнике товаров или в качестве базовой для других единиц измерения." 
            type="warning" 
            showIcon 
            style={{ marginBottom: 16 }}
          />
          <Form.Item name="id_um" label="ID удаляемой единицы" rules={[{ required: true }]}>
            <Input type="number" />
          </Form.Item>
          <Button type="primary" danger htmlType="submit">Удалить единицу измерения</Button>
        </Form>
      )
    }
  ];

  return (
    <div className="units-page-wrapper">
      {/* рабочая область */}
      <div className="workspace-area">
        <Title level={4}>Справочник единиц измерения</Title>
        
        <div className="search-block">
          <div>
            <Text type="secondary" style={{marginRight: "5px"}}>ID единицы измерения для конвертации:</Text>
            <Input 
              value={workspaceId} 
              onChange={e => setWorkspaceId(e.target.value)} 
              onPressEnter={loadWorkspace}
              placeholder="Введите ID (например, 4)" 
              style={{ width: 250, marginTop: 8 }}
            />
          </div>
          <Button type="primary" icon={<SearchOutlined />} onClick={loadWorkspace} loading={loading}>
            Конвертация
          </Button>
        </div>

        {/* Вывод правила конвертации */}
        {conversionRule && (
          <div className="conversion-result">
            <Text strong>Правило конвертации: </Text>
            <Text code style={{ fontSize: '16px', marginLeft: '8px' }}>{conversionRule}</Text>
          </div>
        )}

        <div style={{ marginTop: 24 }}>
          <Text strong>Справочник ЕИ</Text>
          <Table 
            dataSource={units} 
            columns={columns} 
            rowKey="ID_UM" 
            size="small" 
            pagination={{ pageSize: 8 }} 
            style={{ marginTop: 12 }}
            loading={loading}
          />
        </div>
      </div>


      {/* фуункции */}
      {isAdmin &&
        <div className="functions-area">
          <Title level={4}>Операции с единицами измерения</Title>
          <Tabs defaultActiveKey="add" onChange={clearSuccess} items={functionTabs} />
        </div>
      }
      
    </div>
  );
};

export default UMPage;
