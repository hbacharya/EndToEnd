import Config from './config'
import type { ToDoItem } from '../types/todo'

function stripTrailingSlash(url: string) {
  return url.replace(/\/+$/g, '')
}

export async function getTodos(signal?: AbortSignal): Promise<ToDoItem[]> {
  const base = stripTrailingSlash(Config.apiBaseUrl || '')
  const url = `${base}/api/todos`

  const res = await fetch(url, { signal })
  if (!res.ok) {
    const txt = await res.text().catch(() => res.statusText)
    throw new Error(txt || res.statusText)
  }

  return (await res.json()) as ToDoItem[]
}

export default { getTodos }
