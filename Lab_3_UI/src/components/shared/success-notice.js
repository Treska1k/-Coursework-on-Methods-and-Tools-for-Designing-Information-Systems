import { useEffect, useId, useRef } from 'react';
import { message } from 'antd';

const SUCCESS_DURATION_SECONDS = 10;

export function useSuccessToast() {
  const key = useId();
  const scope = useRef(0);

  useEffect(() => () => {
    scope.current += 1;
    message.destroy(key);
  }, [key]);

  function prepare() {
    const startedIn = scope.current;
    return content => {
      if (scope.current === startedIn) {
        message.success({ key, content, duration: SUCCESS_DURATION_SECONDS });
      }
    };
  }

  function clear() {
    scope.current += 1;
    message.destroy(key);
  }

  return [prepare, clear];
}
