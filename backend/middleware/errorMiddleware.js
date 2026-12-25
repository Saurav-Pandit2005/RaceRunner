export function notFound(_req, res) {
  res.status(404).json({ success: false, message: 'Route not found' });
}

export function errorHandler(error, _req, res, next) {
  if (res.headersSent) return next(error);
  const status = Number.isInteger(error.status) && error.status >= 400 && error.status < 600 ? error.status : 500;
  res.status(status).json({ success: false, message: status === 400 ? 'Invalid request' : status === 413 ? 'Request too large' : 'Request failed' });
}
