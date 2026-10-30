import React, { useState, useEffect, useMemo } from "react";
import { useNavigate } from "react-router-dom";
import { Tree, Spin, Alert, Typography, Button } from 'antd';
import { 
  FolderOutlined, 
  GoldOutlined, 
  UnorderedListOutlined 
} from '@ant-design/icons';
import './ClassTree.css';

const { Title, Text } = Typography;

// функция преобразования массива из БД в дерево
const buildAntdTree = (flatData, showID) => {
  const map = {};
  const roots = [];

  flatData.forEach(node => {
    const uniqueKey = `${node.NODE_TYPE}-${node.ID}`;
    
    let iconNode;
    if (node.NODE_TYPE === 'CLASS') {
        iconNode = <FolderOutlined />;
    } else if (node.NODE_TYPE === 'PRODUCT') {
        iconNode = <GoldOutlined style={{ color: '#fa8c16' }} />;
    } else if (node.NODE_TYPE === 'ENUM_VAL') {
        iconNode = <UnorderedListOutlined style={{ color: '#1890ff' }} />;
    }

    map[uniqueKey] = {
      ...node,
      key: uniqueKey, 
      title: `${node.NAME} ${showID ? `(ID: ${node.ID})` : ''}`,
      icon: iconNode,
      children: [],
      isLeaf: node.NODE_TYPE === 'PRODUCT' || node.NODE_TYPE === 'ENUM_VAL' 
    };
  });

  flatData.forEach(node => {
    const uniqueKey = `${node.NODE_TYPE}-${node.ID}`;
    const mappedNode = map[uniqueKey];

    if (node.PARENT_ID !== null) {
      const parentKey = `CLASS-${node.PARENT_ID}`; 
      
      if (map[parentKey]) {
        map[parentKey].children.push(mappedNode);
      }
    } else {
      // если родителя нет, это корневой узел
      roots.push(mappedNode);
    }
  });

  Object.values(map).forEach(node => {
    if (node.NODE_TYPE === 'CLASS' && node.children.length === 0) {
      node.isLeaf = true;  
      node.icon = <span />;
    }
  });

  return roots;
};

const ClassTree = () => {
  const [rawData, setRawData] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);
  const [showID, setShowID] = useState(false);

  const navigate = useNavigate();

  const treeData = useMemo(() => {
    return buildAntdTree(rawData, showID);
  }, [rawData, showID]);

  useEffect(() => {
    // делаем запрос к бэкенду
    fetch('http://localhost:5000/api/tree')
      .then(response => {
        if (!response.ok) throw new Error('Ошибка при загрузке данных с сервера');
        return response.json();
      })
      .then(data => {
        const treeArray = data.data || data; 
        setRawData(treeArray);
        setLoading(false);
      })
      .catch(err => {
        setError(err.message);
        setLoading(false);
      });
  }, []);

  // обработчик клика по узлу дерева
  const handleSelect = (selectedKeys, info) => {
    const nodeData = info.node;
    console.log('Выбран узел:', nodeData);
  };

  const handleDoubleClick = (e, node) => {
    if (node.NODE_TYPE === 'CLASS') {
      sessionStorage.setItem('savedClassId', node.ID);
      navigate('/classes');
    } else if (node.NODE_TYPE === 'PRODUCT') {
      sessionStorage.setItem('savedProductId', node.ID);
      navigate('/products');
    } else if (node.NODE_TYPE === 'ENUM_VAL') {
      //для значения перечисления мы переходим на страницу его родителя
      sessionStorage.setItem('savedEnumId', node.PARENT_ID); 
      navigate('/enums');
    }
  };

  const handleShowIDButtonClick = () => {
    setShowID(prevShowID => !prevShowID)
  }

  if (loading) {
    return (
      <div style={{ display: 'flex', justifyContent: 'center', alignItems: 'center', height: '100vh' }}>
        <Spin size="large" tip="Загрузка структуры классификатора..." />
      </div>
    );
  }

  return (
    <div className="class-tree-wrapper">
      <div className="tree-workspace-area">
        <Title level={4}>Дерево классификатора</Title>
        <div className="tree-info-area">
          <Text type="secondary">
            Здесь отображается полное дерево классов, привязанных к ним изделий и справочников перечислений.
          </Text>
          <Button type="primary" onClick={handleShowIDButtonClick}>
            {showID ? "Скрыть ID" : "Показать ID"}
          </Button>
        </div>
           
        {error ? (
          <Alert title="Ошибка" description={error} type="error" showIcon style={{ marginTop: '20px' }} />
        ) : (
          <div className="tree-container">
            <Tree
              showIcon
              defaultExpandAll={true} 
              treeData={treeData}
              onSelect={handleSelect}
              onDoubleClick={handleDoubleClick}
            />
          </div>
        )}
      </div>
    </div>
  );
};

export default ClassTree;