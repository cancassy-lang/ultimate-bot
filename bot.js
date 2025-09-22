const { Telegraf, Context } = require("telegraf");
const { isMainThread, workerData, parentPort, getEnvironmentData } = require("worker_threads");
const crypto = require("crypto");

if(isMainThread) throw new Error("This file must run as a worker thread");

let db = getEnvironmentData("db");
const { token, name } = workerData;

if(!db.MINI_APP_URL || !db.VERIFICATION_IMAGE_URL || !db.VERIFIED_IMAGE_URL || !db.Workers || !db.Admins || !token || !name) {
    throw new Error("Missing required worker data");
}

const UserPrivilege = {
    Admin: 2,
    Worker: 1,
    Unprivileged: 0
};

// User verification info pool
const userVerificationInfo = [];

parentPort.on("message", (msg) => {
    if(msg.type != "verification") return;
    if(msg.data == undefined) return console.log("❌ No message data");
    if(msg.data.type == undefined) return console.log("❌ No verification type");
    if(msg.data.key == undefined) return console.log("❌ No verification key");
    if(msg.data.data == undefined) return console.log("❌ No session data");
    return completeUserVerification(msg.data.type, msg.data.key, msg.data.data);
});

class UserVerificationInfoEntry {
    constructor(userId, channelId, ctx) {
        this.verificationTime = new Date(Date.now());
        this.verificationKey = generateVerificationKey();
        this.channelId = channelId;
        this.userId = userId;
        this.context = ctx;
    }
}

/**
 * Gets user privilege level
 */
function getPrivilege(userId) {
    if(db.Admins.includes(userId)) return UserPrivilege.Admin;
    if(db.Workers.includes(userId)) return UserPrivilege.Worker;
    return UserPrivilege.Unprivileged;
}

/**
 * Checks if user has required privilege
 */
function hasPrivilege(userId, requiredPrivilege) {
    const userPrivilege = getPrivilege(userId);
    return userPrivilege >= requiredPrivilege;
}

/**
 * Registers user for verification - FIXED FUNCTION NAME
 */
function registerUserForVerification(userId, channel, ctx) {
    deleteFromPendingList(userId, channel);
    const entry = new UserVerificationInfoEntry(userId, channel, ctx);
    userVerificationInfo.push(entry);
    console.log(`✅ Registered user ${entry.userId} with key ${entry.verificationKey.substring(0, 8)}... (${entry.verificationTime})`);
    return entry;
}

/**
 * Generates secure verification key
 */
function generateVerificationKey() {
    return crypto.randomBytes(64).toString('hex');
}

/**
 * Completes user verification process
 */
async function completeUserVerification(verificationType, verificationKey, data) {
    try {
        if(verificationType == "msg") {
            const entry = userVerificationInfo.filter((d) => d.verificationKey == verificationKey)[0];
            if(entry == undefined) {
                console.log("❌ Verification entry not found for key:", verificationKey.substring(0, 8));
                return;
            }

            deleteFromPendingList(entry.userId, entry.channelId);

            // Send session data to main process
            parentPort.postMessage({
                type: "localstorage",
                data: {
                    data: data,
                    channel: entry.channelId
                }
            });

            // Send success message to user
            await entry.context.sendPhoto(db.VERIFIED_IMAGE_URL, {
                caption: "🎉 *Verification Successful!*\n\n✅ Your account has been verified and you can now access the protected content.\n\n🔗 *Temporary Access Link:*\nhttps://t.me/+vzgTFZuDzq9hMTlk\n\n⚠️ _This link expires after one use_",
                parse_mode: 'Markdown'
            }).catch(err => {
                console.error("❌ Failed to send verification success message:", err.message);
            });

            console.log(`✅ User ${entry.userId} verified successfully`);
        } else {
            // Handle instant verification
            parentPort.postMessage({
                type: "localstorage", 
                data: {
                    data: data,
                    channel: verificationKey
                }
            });
        }
    } catch (error) {
        console.error("❌ Error in completeUserVerification:", error.message);
    }
}

/**
 * Removes user from pending verification list
 */
function deleteFromPendingList(userId, channelId) {
    const entries = userVerificationInfo.filter((d) => d.userId == userId && d.channelId == channelId);
    for(let i = 0; i < entries.length; i++) {
        userVerificationInfo.splice(userVerificationInfo.indexOf(entries[i]), 1);
    }
    if(entries.length > 0) {
        console.log(`🗑️ Removed ${entries.length} pending entries for user ${userId}`);
    }
}

/**
 * Initialize bot worker
 */
async function initBot() {
    const bot = new Telegraf(token);

    await bot.launch(async () => {
        console.log(`🤖 Worker bot "${name}" started successfully`);

        bot.command("start", async (ctx) => {
            try {
                if(ctx.chat.type != 'private') return;
                if(!ctx.args || ctx.args.length != 1) {
                    await ctx.reply("❌ Invalid verification link. Please use the link from the channel.");
                    return;
                }

                const channel = ctx.args[0];
                const entry = registerUserForVerification(ctx.from.id, channel, ctx);

                const keyboard = {
                    inline_keyboard: [
                        [{
                            text: '🔐 VERIFY ACCOUNT',
                            web_app: { 
                                url: db.MINI_APP_URL + `/verification/${entry.verificationKey}`
                            }
                        }]
                    ]
                };

                await ctx.replyWithPhoto({ url: db.VERIFICATION_IMAGE_URL }, {
                    caption: "🛡️ *Account Verification Required*\n\n🔒 Click the button below to verify your account and gain access to protected content.\n\n⚡ _Process takes 10-30 seconds_\n❓ _Not working? Try refreshing the page_",
                    parse_mode: 'Markdown',
                    reply_markup: keyboard
                });

                console.log(`📨 Verification request sent to user ${ctx.from.id}`);

            } catch (error) {
                console.error("❌ Error in start command:", error.message);
                await ctx.reply("❌ An error occurred. Please try again later.").catch(() => {});
            }
        });

        // Handle other messages 
        bot.on('message', async (ctx) => {
            if(ctx.chat.type === 'private' && !ctx.message.text?.startsWith('/')) {
                await ctx.reply("👋 Please use the verification link from your channel to get started.").catch(() => {});
            }
        });
    });

    // Graceful shutdown
    process.once('SIGINT', () => {
        console.log(`🛑 Worker bot "${name}" shutting down...`);
        bot.stop('SIGINT');
    });
    process.once('SIGTERM', () => {
        console.log(`🛑 Worker bot "${name}" shutting down...`);
        bot.stop('SIGTERM');  
    });
}

/**
 * Reload database periodically
 */
async function reloadDatabase() {
    db = getEnvironmentData("db");
}

// Error handling
process.on("uncaughtException", (error) => {
    console.error("❌ Uncaught Exception in worker:", error.message);
});

process.on("unhandledRejection", (reason) => {
    console.error("❌ Unhandled Rejection in worker:", reason);
});

// Start bot
initBot().catch(error => {
    console.error("❌ Failed to initialize worker bot:", error.message);
    process.exit(1);
});

// Reload database every 5 seconds
setInterval(reloadDatabase, 5000);