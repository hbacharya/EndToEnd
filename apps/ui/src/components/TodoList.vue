<script setup lang="ts">
import { ref, onMounted, onUnmounted } from 'vue'
import type { ToDoItem } from '../types/todo'
import { getTodos } from '../services/api'

const todos = ref<ToDoItem[]>([])
const loading = ref(false)
const error = ref<string | null>(null)

let controller: AbortController | null = null

async function load() {
  controller?.abort()
  controller = new AbortController()
  loading.value = true
  error.value = null
  try {
    todos.value = await getTodos(controller.signal)
  } catch (e: unknown) {
    if (e instanceof Error && e.name === 'AbortError') return
    error.value = e instanceof Error ? e.message : String(e)
  } finally {
    loading.value = false
  }
}

onMounted(() => {
  load()
})

onUnmounted(() => {
  controller?.abort()
})
</script>

<template>
  <section>
    <header style="display:flex;gap:8px;align-items:center;margin-bottom:12px">
      <h2>ToDos</h2>
      <button @click="load" :disabled="loading">Refresh</button>
      <span v-if="loading">Loading…</span>
    </header>

    <div v-if="error" style="color:var(--danger,#b00020)">{{ error }}</div>

    <table v-if="!loading && todos.length" border="1" cellspacing="0" cellpadding="6" style="width:100%;border-collapse:collapse">
      <thead>
        <tr>
          <th style="text-align:left;">Id</th>
          <th style="text-align:left;">Title</th>
        </tr>
      </thead>
      <tbody>
        <tr v-for="t in todos" :key="t.id">
          <td style="font-family:monospace">{{ t.id }}</td>
          <td>{{ t.title }}</td>
        </tr>
      </tbody>
    </table>

    <div v-else-if="!loading && !todos.length">No todos found.</div>
  </section>
</template>

<style scoped>
button {
  padding: 6px 10px;
  border-radius: 4px;
}
</style>
