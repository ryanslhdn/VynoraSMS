import { redis } from './_db'
import crypto from 'crypto'

export default async function handler(req, res) {
  if (req.method !== 'POST') return res.status(405).json({ error: 'Method not allowed' })
  
  const { username, password } = req.body
  if (!username || username.length < 3) return res.status(400).json({ error: 'Username invalid' })
  if (!password || password.length < 4) return res.status(400).json({ error: 'Password must be at least 4 characters' })

  const cleanUsername = username.toLowerCase().replace(/[^a-z0-9_]/g, '')
  const adminUsername = process.env.ADMIN_USERNAME || 'admin_vynora'
  const adminPassword = process.env.ADMIN_PASSWORD // Wajib di-set di Vercel
  const isAdmin = cleanUsername === adminUsername
  
  // 1. CEK APAKAH USER DI-BAN
  const isBanned = await redis.sismember('banned_users', cleanUsername)
  if (isBanned) return res.status(403).json({ error: 'This account has been suspended by Admin.' })

  // 2. PROTEKSI KHUSUS ADMIN
  if (isAdmin) {
    if (!adminPassword) {
      return res.status(500).json({ error: 'ADMIN_PASSWORD is not configured in Vercel.' })
    }
    if (password !== adminPassword) {
      return res.status(401).json({ error: 'Invalid admin credentials.' })
    }
  } else {
    // 3. VALIDASI UNTUK USER BIASA
    let savedPassword = await redis.get(`user:${cleanUsername}:password`)
    
    if (!savedPassword) {
      // REGISTER BARU: Simpan password
      await redis.set(`user:${cleanUsername}:password`, password)
      await redis.sadd('all_users', cleanUsername)
    } else {
      if (savedPassword !== password) {
        return res.status(401).json({ error: 'Incorrect password for this username.' })
      }
    }
  }

  // 4. BUAT / AMBIL TOKEN
  let token = await redis.get(`user:${cleanUsername}:token`)
  if (!token) {
    token = `vyn_${crypto.randomUUID().replace(/-/g, '')}`
    await redis.set(`user:${cleanUsername}:token`, token)
    await redis.sadd('all_users', cleanUsername)
  }
  
  await redis.set(`token:${token}`, cleanUsername)
  await redis.set(`user:${cleanUsername}:last_active`, Date.now().toString())
  
  res.status(200).json({ username: cleanUsername, token, isAdmin })
}
