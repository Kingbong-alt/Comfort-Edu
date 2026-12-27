import os
import threading
from http.server import HTTPServer, BaseHTTPRequestHandler
from telegram import Update, ReplyKeyboardMarkup, InlineKeyboardMarkup, InlineKeyboardButton
from telegram.ext import (
    Application, CommandHandler, MessageHandler, CallbackQueryHandler,
    ConversationHandler, ContextTypes, filters
)
from supabase import create_client, Client

# ==========================================
# SOZLAMALAR (Render Environment Variables dan oladi)
# ==========================================
BOT_TOKEN = (os.getenv("BOT_TOKEN") or "").strip().strip('"').strip("'")
SUPABASE_URL = (os.getenv("SUPABASE_URL") or "").strip().strip('"').strip("'")
SUPABASE_KEY = (os.getenv("SUPABASE_KEY") or "").strip().strip('"').strip("'")

if not BOT_TOKEN or not SUPABASE_URL or not SUPABASE_KEY:
    print("DEBUG ENV:", {
        "has_token": bool(BOT_TOKEN),
        "has_url": bool(SUPABASE_URL),
        "has_key": bool(SUPABASE_KEY),
    })
    raise ValueError("Environment Variables (BOT_TOKEN, SUPABASE_URL, SUPABASE_KEY) to'liq emas!")

supabase: Client = create_client(SUPABASE_URL, SUPABASE_KEY)

# Holatlar (States)
SEARCH_STUDENT = 1
REG_NAME, REG_PHONE, REG_AGE, REG_COURSE, REG_CONFIRM = range(2, 7)

# Asosiy menyu (Writing check olib tashlangan!)
MAIN_MENU = ReplyKeyboardMarkup(
    [
        ["👥 Farzandim natijalari"],
        ["📝 Kursga yozilish", "📚 Kurslar"],
        ["🌐 Til / Язык"],
    ],
    resize_keyboard=True
)


# ==========================================
# RENDER UCHUN KICHIK WEB SERVER (uzilib qolmasligi uchun)
# ==========================================
class HealthHandler(BaseHTTPRequestHandler):
    def do_GET(self):
        self.send_response(200)
        self.end_headers()
        self.wfile.write(b"Comfort Edu Bot is running!")

    def log_message(self, format, *args):
        return


def run_health_server():
    port = int(os.getenv("PORT", "10000"))
    server = HTTPServer(("0.0.0.0", port), HealthHandler)
    server.serve_forever()


# ==========================================
# BOT FUNKSIYALARI
# ==========================================
async def start(update: Update, context: ContextTypes.DEFAULT_TYPE):
    name = update.effective_user.first_name or "do'st"
    await update.message.reply_text(
        f"Assalomu alaykum, {name}! <b>Comfort Edu</b> o‘quv markazi botiga xush kelibsiz.\n\n"
        "Kerakli bo‘limni tanlang 👇",
        parse_mode="HTML",
        reply_markup=MAIN_MENU
    )
    return ConversationHandler.END


# 1. FARZANDIM NATIJALARI
async def results_prompt(update: Update, context: ContextTypes.DEFAULT_TYPE):
    await update.message.reply_text(
        "Farzandingizning ism va familiyasini yozing (masalan: <i>Aliyev Vali</i>):",
        parse_mode="HTML",
        reply_markup=ReplyKeyboardMarkup([["⬅️ Orqaga"]], resize_keyboard=True)
    )
    return SEARCH_STUDENT


async def results_search(update: Update, context: ContextTypes.DEFAULT_TYPE):
    query = update.message.text.strip()
    if query == "⬅️ Orqaga":
        await start(update, context)
        return ConversationHandler.END

    parts = query.split()
    try:
        res = supabase.table("profiles").select("id,first_name,last_name,coins,certificates").eq("role", "student").execute()
        found = None
        q_low = query.lower()
        for p in (res.data or []):
            full = f"{p.get('first_name') or ''} {p.get('last_name') or ''}".strip().lower()
            if q_low in full or (len(parts) >= 2 and parts[0].lower() in full and parts[1].lower() in full):
                found = p
                break

        if not found:
            await update.message.reply_text(
                "❌ Bunday ism-familiyali o‘quvchi topilmadi.\nIltimos, qaytadan to‘g‘ri yozing:",
                reply_markup=ReplyKeyboardMarkup([["⬅️ Orqaga"]], resize_keyboard=True)
            )
            return SEARCH_STUDENT

        student_id = found["id"]
        full_name = f"{found.get('first_name') or ''} {found.get('last_name') or ''}".strip()
        coins = found.get("coins") or 0
        certs = found.get("certificates") or "Hozircha sertifikatlar yo‘q"

        # Davomatni hisoblash
        att_res = supabase.table("attendance").select("status").eq("student_id", student_id).execute()
        present = absent = excused = 0
        for a in (att_res.data or []):
            st = a.get("status")
            if st == "present":
                present += 1
            elif st == "absent":
                absent += 1
            elif st == "excused":
                excused += 1

        msg = (
            f"👤 <b>O‘quvchi:</b> {full_name}\n"
            f"⭐ <b>Yig‘gan ballari (coin):</b> {coins} ta\n\n"
            f"📊 <b>Davomat:</b>\n"
            f"  ✅ Keldi: {present} ta\n"
            f"  ❌ Kelmadi: {absent} ta\n"
            f"  🟡 Sababli: {excused} ta\n\n"
            f"🏆 <b>Sertifikatlar:</b>\n{certs}"
        )
        await update.message.reply_text(msg, parse_mode="HTML", reply_markup=MAIN_MENU)
        return ConversationHandler.END
    except Exception as e:
        await update.message.reply_text(f"Xatolik yuz berdi: {e}", reply_markup=MAIN_MENU)
        return ConversationHandler.END


# 2. KURSLAR RO'YXATI
async def show_courses(update: Update, context: ContextTypes.DEFAULT_TYPE):
    try:
        res = supabase.table("groups").select("name,price").execute()
        lines = []
        for g in (res.data or []):
            name = g.get("name") or "Kurs"
            price = g.get("price")
            if price:
                lines.append(f"• <b>{name}</b> — {price}")
            else:
                lines.append(f"• <b>{name}</b>")

        text = "📚 <b>Bizning kurslar</b>\n\n" + ("\n".join(lines) if lines else "Hozircha kurslar qo‘shilmagan.")
        inline = InlineKeyboardMarkup([[InlineKeyboardButton("📝 Kursga yozilish", callback_data="start_reg")]])
        await update.message.reply_text(text, parse_mode="HTML", reply_markup=inline)
    except Exception as e:
        await update.message.reply_text(f"Kurslarni yuklashda xato: {e}")


# 3. KURSGA YOZILISH (ARIZA QABUL QILISH)
async def reg_start_msg(update: Update, context: ContextTypes.DEFAULT_TYPE):
    await update.message.reply_text(
        "Ism va familiyangizni kiriting:",
        reply_markup=ReplyKeyboardMarkup([["⬅️ Bekor qilish"]], resize_keyboard=True)
    )
    return REG_NAME
    if __name__ == "__main__":
    main()
