import React from 'react';
import {useState} from 'react';
import { BrowserRouter, Routes, Route, useNavigate, useLocation, Navigate } from 'react-router-dom';
import { Layout, Menu, Typography, Button } from 'antd';
import { 
  FolderOutlined, 
  DatabaseOutlined, 
  UnorderedListOutlined, 
  SettingOutlined,
  GoldOutlined,
  PercentageOutlined,
  MenuFoldOutlined,
  MenuUnfoldOutlined,
  LogoutOutlined
} from '@ant-design/icons';
import LoginPage from './components/pages/LoginPage/LoginPage.jsx';
import ClassTree from './components/pages/ClassTree/ClassTree.jsx';
import ClassesPage from './components/pages/ClassesPage/ClassesPage.jsx';
import UMPage from './components/pages/UMPage/UMPage.jsx';
import EnumsPage from './components/pages/EnumsPage/EnumsPage.jsx';
import ParamsPage from './components/pages/ParamsPage/ParamsPage.jsx';
import ProductsPage from './components/pages/ProductsPage/ProductsPage.jsx';

const { Header, Sider, Content } = Layout;
const { Title } = Typography;

const AppLayout = ({ auth, setAuth }) => {
  const navigate = useNavigate();
  const location = useLocation();
  // состояние свернутого меню 
  const [collapsed, setCollapsed] = useState(false);

  //функция выхода из системы
  const handleLogout = () => {
    localStorage.removeItem('auth');
    setAuth(null);
  };

  //настройка пунктов бокового меню
  const menuItems = [
    { key: '/class_tree', icon: <DatabaseOutlined />, label: 'Классификатор' },
    { key: '/products', icon: <GoldOutlined />, label: 'Изделия' },
    { key: '/classes', icon: <FolderOutlined />, label: 'Классы' },
    { key: '/enums', icon: <UnorderedListOutlined />, label: 'Перечисления' },
    { key: '/parameters', icon: <SettingOutlined />, label: 'Параметры' },
    { key: '/units', icon: <PercentageOutlined />, label: 'Единицы измерения' },
  ];

  return (
    <Layout style={{ minHeight: '100vh' }}>
      
      {/* боковая панель */}
      <Sider 
        collapsible 
        collapsed={collapsed} 
        onCollapse={(value) => setCollapsed(value)}
        width={250} 
        theme="dark"
        trigger={null} 
      >
        <div style={{ 
          height: '64px', 
          padding: '16px', 
          color: 'white', 
          textAlign: 'center',
          overflow: 'hidden',
          whiteSpace: 'nowrap',
          transition: 'all 0.2s'
        }}>
          <Title level={5} style={{ color: 'white', margin: 0 }}>
            {collapsed ? '' : 'Классификатор изделий'}
          </Title>
        </div>

        <Menu 
          theme="dark" 
          mode="inline" 
          selectedKeys={[location.pathname]} 
          items={menuItems}
          onClick={(e) => navigate(e.key)} 
        />
      </Sider>

      <Layout>
        <Header style={{ 
          background: '#fff', 
          padding: '0 24px', 
          display: 'flex', 
          justifyContent: 'space-between', 
          alignItems: 'center',
          boxShadow: '0 1px 4px rgba(0,21,41,.08)'
        }}>
          <Button
            type="text"
            icon={collapsed ? <MenuUnfoldOutlined /> : <MenuFoldOutlined />}
            onClick={() => setCollapsed(!collapsed)}
            style={{ fontSize: '16px', width: 64, height: 64 }}
          />
          <div style={{ display: 'flex', alignVertical: 'center', gap: '15px', alignItems: 'center' }}>
            <span style={{ color: '#888' }}>
              Вы вошли как: <b>{auth?.role === 'admin' ? 'Администратор' : 'Пользователь'}</b>
            </span>
            <Button type="primary" danger onClick={handleLogout}>
              Выйти
            </Button>
          </div>
        </Header>
        
        <Content style={{ margin: '24px 16px', padding: 24, background: '#fff', borderRadius: 8 }}>
          {/* рутинг */}
          <Routes>
            <Route path="/" element={<ClassTree />} /> {/* главная страница по умолчанию */}
            <Route path="/class_tree" element={<ClassTree auth={auth} />} />
            <Route path="/products" element={<ProductsPage/>} />
            <Route path="/classes" element={<ClassesPage auth={auth} />} />
            <Route path="/enums" element={<EnumsPage auth={auth} />} />
            <Route path="/parameters" element={<ParamsPage auth={auth} />} />
            <Route path="/units" element={<UMPage auth={auth} />} />
            <Route path="*" element={<Navigate to="/" replace />} />
          </Routes>
        </Content>
      </Layout>
    </Layout>
  );
};


const App = () => {
  // состояние авторизации из localStorage
  const [auth, setAuth] = useState(() => {
    const savedAuth = localStorage.getItem('auth');
    return savedAuth ? JSON.parse(savedAuth) : null;
  });

  return (
    <BrowserRouter>
      <Routes>
        {/*если пользователь уже вошел, перенаправляем на главную */}
        <Route 
          path="/login" 
          element={!auth ? <LoginPage setAuth={setAuth} /> : <Navigate to="/" replace />} 
        />
        
        {/* если auth равен null — переход на авторизацию */}
        <Route 
          path="/*" 
          element={auth ? <AppLayout auth={auth} setAuth={setAuth} /> : <Navigate to="/login" replace />} 
        />
      </Routes>
    </BrowserRouter>
  );
};

export default App;
