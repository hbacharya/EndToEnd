import { describe, it, expect, vi } from 'vitest'

import { flushPromises, mount } from '@vue/test-utils'
import App from '../../src/App.vue'

vi.mock('../../src/services/api', () => ({
  getTodos: vi.fn().mockResolvedValue([{ id: '1', title: 'Mocked todo' }]),
}))

describe('App', () => {
  it('renders the heading and the todos returned by the API', async () => {
    const wrapper = mount(App)
    await flushPromises()

    expect(wrapper.find('h1').text()).toBe('ToDo UI')
    expect(wrapper.text()).toContain('Mocked todo')
  })
})
