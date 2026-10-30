import React, { useState } from 'react';
import './LoginPage.css'; 

const LoginPage = ({setAuth}) => {
  //состояния для хранения выбранной роли, введенных данных и ошибок
  const [login, setLogin] = useState('');
  const [password, setPassword] = useState('');
  const [error, setError] = useState('');

  //обработчик отправки формы
  const handleSubmit = (e) => {
    e.preventDefault();
    setError(''); 

    // проверка, что оба поля заполнены
    if (!login.trim() || !password.trim()) {
      setError('Пожалуйста, введите логин и пароль');
      return;
    }

    //определение роли по введенным данным
    if (login === 'admin' && password === 'admin123') {
      const sessionData = { login: 'admin', role: 'admin' };
      localStorage.setItem('auth', JSON.stringify(sessionData)); // сохраняем авторизацию
      setAuth(sessionData); // обновляем состояние в App
    } else if(login === 'user' && password === 'user123') {
      const sessionData = { login: login, role: 'user' };
      localStorage.setItem('auth', JSON.stringify(sessionData)); // сохраняем авторизацию
      setAuth(sessionData); // обновляем состояние в App
    }
    else {
      setError('Введён неверный логин или пароль');
      return;
    }
  };

  return (
    <div className="login-page">
      <div className="login-card">
        <h2 className="login-title">Вход в систему</h2>

        {/* вывод ошибки */}
        {error && <div className="error-message">{error}</div>}

        {/* форма входа */}
       <form onSubmit={handleSubmit}>
          <div className="form-group">
            <label>Логин</label>
            <input
              type="text"
              className="form-control"
              value={login}
              onChange={(e) => setLogin(e.target.value)}
              placeholder="Введите логин"
            />
          </div>

          <div className="form-group">
            <label>Пароль</label>
            <input
              type="password"
              className="form-control"
              value={password}
              onChange={(e) => setPassword(e.target.value)}
              placeholder="Введите пароль"
            />
          </div>

          <button type="submit" className="submit-btn">
            Войти
          </button>
        </form>
      </div>
    </div>
  );
};

export default LoginPage;