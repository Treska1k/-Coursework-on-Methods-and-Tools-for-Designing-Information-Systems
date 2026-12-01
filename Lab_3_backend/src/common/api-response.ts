export function successMessage(message?: string) {
  return { success: true, message: message ?? 'Операция выполнена' };
}

export function mutationResponse({
  message,
  id,
}: {
  message?: string;
  id?: number;
}) {
  const response = successMessage(message);
  return id === undefined ? response : { ...response, data: { id } };
}
