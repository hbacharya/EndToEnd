export const Config = {
  // Vite environment variable: VITE_API_BASE_URL
  // Fallback to localhost for development mode
  apiBaseUrl:
    (import.meta.env.VITE_API_BASE_URL as string) ||
    ((import.meta.env.MODE as string) === 'development' ? 'https://localhost:7065' : ''),
  mode: (import.meta.env.MODE as string) || 'development',
}

export default Config
