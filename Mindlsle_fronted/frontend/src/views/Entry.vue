<template>
  <div class="entry-container">
    <div class="bg-decoration">
      <div class="blob blob-1"></div>
      <div class="blob blob-2"></div>
    </div>

    <div class="content">
      <div class="brand">
        <div class="brand-logo">🌿</div>
        <h1>MindIsle 心屿</h1>
        <p>青少年心理关怀平台 · 请选择登录身份</p>
      </div>

      <div class="role-cards">
        <div class="role-card student-card" @click="$router.push('/student/login')">
          <div class="role-icon">🎓</div>
          <h3>学生登录</h3>
          <p>树洞倾诉 · AI 陪伴 · 心理测评</p>
        </div>

        <div class="role-card teacher-card" @click="$router.push('/teacher/login')">
          <div class="role-icon">👩‍🏫</div>
          <h3>教师登录</h3>
          <p>预警名单 · 学生档案 · 心理报告</p>
        </div>

        <div class="role-card admin-card" @click="$router.push('/admin/login')">
          <div class="role-icon">⚙️</div>
          <h3>管理员登录</h3>
          <p>数据看板 · 用户管理 · 系统配置</p>
        </div>
      </div>
    </div>
  </div>
</template>

<script setup>
</script>

<style scoped>
.entry-container {
  height: 100vh;
  display: flex;
  justify-content: center;
  align-items: center;
  background: linear-gradient(135deg, #2d4a3e 0%, #3d5a4e 50%, #4a6b5d 100%);
  position: relative;
  overflow: hidden;
}
.bg-decoration { position: absolute; inset: 0; pointer-events: none; }
.blob { position: absolute; border-radius: 50%; filter: blur(80px); opacity: 0.4; }
.blob-1 { width: 400px; height: 400px; background: #5cb895; top: -100px; left: -100px; }
.blob-2 { width: 350px; height: 350px; background: #8dd4b8; bottom: -80px; right: -80px; }

.content { position: relative; z-index: 1; text-align: center; }

.brand { margin-bottom: 60px; color: #fff; }
.brand-logo { font-size: 72px; margin-bottom: 16px; }
.brand h1 { font-size: 48px; font-weight: 800; margin: 0 0 8px 0; letter-spacing: 4px; }
.brand p { font-size: 16px; opacity: 0.8; margin: 0; letter-spacing: 1px; }

.role-cards {
  display: flex;
  gap: 32px;
  justify-content: center;
}
.role-card {
  width: 240px;
  padding: 40px 24px;
  border-radius: 20px;
  background: rgba(255,255,255,0.95);
  cursor: pointer;
  transition: all 0.3s ease;
  box-shadow: 0 10px 40px rgba(0,0,0,0.2);
}
.role-card:hover {
  transform: translateY(-8px);
  box-shadow: 0 20px 50px rgba(0,0,0,0.3);
}
.role-icon { font-size: 56px; margin-bottom: 16px; }
.role-card h3 { margin: 0 0 8px 0; font-size: 22px; color: #2d4a3e; }
.role-card p { margin: 0; font-size: 13px; color: #6b8a7c; line-height: 1.6; }

.student-card:hover { border: 3px solid #5cb895; }
.teacher-card:hover { border: 3px solid #e8a87c; }
.admin-card:hover { border: 3px solid #7b8cde; }
</style>
