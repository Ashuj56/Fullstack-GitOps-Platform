import { FormEvent, useEffect, useState } from 'react'
import { supabase } from './lib/supabase'

interface Item {
  id: number
  title: string
  description: string
  created_at?: string
}

export default function App() {
  const [items, setItems] = useState<Item[]>([])
  const [title, setTitle] = useState('')
  const [description, setDescription] = useState('')
  const [health, setHealth] = useState<'checking' | 'ok' | 'error'>('checking')
  const [error, setError] = useState<string | null>(null)

  async function loadData() {
    try {
      const healthRes = await fetch('/api/health')
      setHealth(healthRes.ok ? 'ok' : 'error')

      const itemsRes = await fetch('/api/items')
      if (!itemsRes.ok) throw new Error(`API returned ${itemsRes.status}`)
      const data = await itemsRes.json()
      setItems(data.items ?? [])
      setError(null)
    } catch (err) {
      setHealth('error')
      setError(err instanceof Error ? err.message : 'Failed to load items')
    }
  }

  useEffect(() => {
    void loadData()
  }, [])

  async function handleSubmit(e: FormEvent) {
    e.preventDefault()
    if (!title.trim()) return
    try {
      const res = await fetch('/api/items', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ title, description }),
      })
      if (!res.ok) throw new Error(`Create failed (${res.status})`)
      setTitle('')
      setDescription('')
      await loadData()
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Failed to create item')
    }
  }

  return (
    <main style={{ maxWidth: 720, margin: '3rem auto', fontFamily: 'system-ui, sans-serif', padding: '0 1rem' }}>
      <header style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: '2rem' }}>
        <div>
          <h1 style={{ margin: 0 }}>AKS GitOps + Observability</h1>
          <p style={{ color: '#64748b', margin: '0.25rem 0 0' }}>
            React + FastAPI + Supabase Cloud + ArgoCD + Prometheus
          </p>
          <p style={{ color: '#64748b', margin: '0.25rem 0 0' }}>
            Testing and Breaking the Apps
          </p>
        </div>
        <div style={{ textAlign: 'right', fontSize: '0.875rem' }}>
          <div>API Health: <strong>{health.toUpperCase()}</strong></div>
          <div>Supabase SDK: <strong>{supabase ? 'Configured' : 'Optional/Backend-only'}</strong></div>
        </div>
      </header>

      <form onSubmit={handleSubmit} style={{ display: 'flex', gap: '0.5rem', marginBottom: '1.5rem' }}>
        <input
          type="text"
          placeholder="Item title"
          value={title}
          onChange={(e) => setTitle(e.target.value)}
          required
          style={{ flex: 1, padding: '0.5rem' }}
        />
        <input
          type="text"
          placeholder="Description"
          value={description}
          onChange={(e) => setDescription(e.target.value)}
          style={{ flex: 2, padding: '0.5rem' }}
        />
        <button type="submit" style={{ padding: '0.5rem 1rem', cursor: 'pointer' }}>
          Add Item
        </button>
      </form>

      {error && (
        <div style={{ padding: '0.75rem', background: '#fef2f2', color: '#991b1b', borderRadius: 6, marginBottom: '1rem' }}>
          {error}
        </div>
      )}

      <ul style={{ listStyle: 'none', padding: 0, display: 'grid', gap: '0.75rem' }}>
        {items.map((item) => (
          <li key={item.id} style={{ border: '1px solid #e2e8f0', borderRadius: 8, padding: '0.75rem 1rem' }}>
            <strong>{item.title}</strong>
            {item.description && <p style={{ margin: '0.25rem 0 0', color: '#475569' }}>{item.description}</p>}
          </li>
        ))}
      </ul>
    </main>
  )
}
