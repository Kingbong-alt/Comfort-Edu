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
# 3. KURSGA YOZILISH (ARIZA QABUL QILISH)
async def reg_start_msg(update: Update, context: ContextTypes.DEFAULT_TYPE):
    await update.message.reply_text(
        "Ism va familiyangizni kiriting:",
        reply_markup=ReplyKeyboardMarkup([["⬅️ Bekor qilish"]], resize_keyboard=True)
    )
    return REG_NAME


async def reg_start_cb(update: Update, context: ContextTypes.DEFAULT_TYPE):
    query = update.callback_query
    await query.answer()
    await query.message.reply_text(
        "Ism va familiyangizni kiriting:",
        reply_markup=ReplyKeyboardMarkup([["⬅️ Bekor qilish"]], resize_keyboard=True)
    )
    return REG_NAME


async def reg_name(update: Update, context: ContextTypes.DEFAULT_TYPE):
    if update.message.text == "⬅️ Bekor qilish":
        await start(update, context)
        return ConversationHandler.END
    context.user_data["full_name"] = update.message.text.strip()
    await update.message.reply_text("Telefon raqamingizni kiriting (masalan: +998901234567):")
    return REG_PHONE


async def reg_phone(update: Update, context: ContextTypes.DEFAULT_TYPE):
    if update.message.text == "⬅️ Bekor qilish":
        await start(update, context)
        return ConversationHandler.END
    context.user_data["phone"] = update.message.text.strip()
    await update.message.reply_text("Yoshingizni kiriting:")
    return REG_AGE


async def reg_age(update: Update, context: ContextTypes.DEFAULT_TYPE):
    if update.message.text == "⬅️ Bekor qilish":
        await start(update, context)
        return ConversationHandler.END
    context.user_data["age"] = update.message.text.strip()

    res = supabase.table("groups").select("name").execute()
    buttons = [[g["name"]] for g in (res.data or []) if g.get("name")]
    buttons.append(["⬅️ Bekor qilish"])
    await update.message.reply_text(
        "Qaysi kursga yozilmoqchisiz? Tanlang yoki yozib yuboring:",
        reply_markup=ReplyKeyboardMarkup(buttons, resize_keyboard=True)
    )
    return REG_COURSE


async def reg_course(update: Update, context: ContextTypes.DEFAULT_TYPE):
    if update.message.text == "⬅️ Bekor qilish":
        await start(update, context)
        return ConversationHandler.END
    context.user_data["course"] = update.message.text.strip()

    d = context.user_data
    summary = (
        "📋 <b>Ma’lumotlaringizni tekshiring:</b>\n\n"
        f"👤 Ism-familiya: <b>{d['full_name']}</b>\n"
        f"📞 Telefon: <b>{d['phone']}</b>\n"
        f"🎂 Yosh: <b>{d['age']}</b>\n"
        f"📚 Kurs: <b>{d['course']}</b>\n\n"
        "Tasdiqlash uchun <b>«Yuborish»</b> tugmasini bosing:"
    )
    await update.message.reply_text(
        summary,
        parse_mode="HTML",
        reply_markup=ReplyKeyboardMarkup([["✅ Yuborish"], ["⬅️ Bekor qilish"]], resize_keyboard=True)
    )
    return REG_CONFIRM


async def reg_confirm(update: Update, context: ContextTypes.DEFAULT_TYPE):
    if update.message.text != "✅ Yuborish":
        await start(update, context)
        return ConversationHandler.END

    d = context.user_data
    age_val = int(d["age"]) if d["age"].isdigit() else None

    try:
        supabase.table("leads").insert({
            "full_name": d["full_name"],
            "phone": d["phone"],
            "age": age_val,
            "course": d["course"],
            "status": "new",
            "note": f"Telegram bot orqali ({d['age']} yosh)"
        }).execute()

        supabase.table("notifications").insert({
            "title": "Yangi o'quvchi",
            "body": f"{d['full_name']} ({d['age']} yosh, {d['phone']}) — {d['course']} kursiga ariza qoldirdi."
        }).execute()

        await update.message.reply_text(
            "✅ <b>Arizangiz yuborildi!</b>\n\n"
            "Dushanba–Shanba kunlari <b>Makro to‘g‘risidagi binoning 2-qavatiga</b> borib, "
            "administrator bilan suhbatlashing.",
            parse_mode="HTML",
            reply_markup=MAIN_MENU
        )
    except Exception as e:
        await update.message.reply_text(f"Yuborishda xatolik: {e}", reply_markup=MAIN_MENU)

    return ConversationHandler.END


async def cancel(update: Update, context: ContextTypes.DEFAULT_TYPE):
    await start(update, context)
    return ConversationHandler.END


def main():
    threading.Thread(target=run_health_server, daemon=True).start()

    app = Application.builder().token(BOT_TOKEN).build()

    results_conv = ConversationHandler(
        entry_points=[MessageHandler(filters.Regex("^👥 Farzandim natijalari$"), results_prompt)],
        states={SEARCH_STUDENT: [MessageHandler(filters.TEXT & ~filters.COMMAND, results_search)]},
        fallbacks=[CommandHandler("start", start), CommandHandler("cancel", cancel)],
    )

    reg_conv = ConversationHandler(
        entry_points=[
            MessageHandler(filters.Regex("^📝 Kursga yozilish$"), reg_start_msg),
            CallbackQueryHandler(reg_start_cb, pattern="^start_reg$"),
        ],
        states={
            REG_NAME: [MessageHandler(filters.TEXT & ~filters.COMMAND, reg_name)],
            REG_PHONE: [MessageHandler(filters.TEXT & ~filters.COMMAND, reg_phone)],
            REG_AGE: [MessageHandler(filters.TEXT & ~filters.COMMAND, reg_age)],
            REG_COURSE: [MessageHandler(filters.TEXT & ~filters.COMMAND, reg_course)],
            REG_CONFIRM: [MessageHandler(filters.TEXT & ~filters.COMMAND, reg_confirm)],
        },
        fallbacks=[CommandHandler("start", start), CommandHandler("cancel", cancel)],
    )

    app.add_handler(CommandHandler("start", start))
    app.add_handler(results_conv)
    app.add_handler(reg_conv)
    app.add_handler(MessageHandler(filters.Regex("^📚 Kurslar$"), show_courses))

    print("Comfort Edu Bot ishga tushdi...")
    app.run_polling()


if __name__ == "__main__":
    main()
