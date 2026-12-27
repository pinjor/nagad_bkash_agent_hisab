# ADR-0016: নতুন হিসাব asks for the pocket first

- **Status:** Accepted · **Date:** 2026-12-27 · **Decided by:** the owner

**Context.** In নতুন হিসাব the app asked for টাকার পরিমাণ first, then পকেট, then ফোন; the web asked for পকেট, then ফোন, then টাকার পরিমাণ. At the counter the shop knows the pocket (bKash, Nagad, cash …) first.

**Decision** (owner, 2026-12-27: "first pocket select, second money amount input, third phone input field and so on"). On the web and in HISAB360 the form goes: ধরন (টাকা ঢুকেছে / টাকা বের হয়েছে), **পকেট**, **টাকার পরিমাণ** with the ব্যবহারযোগ্য ব্যালেন্স line, then **ফোন** (or ওষুধের নাম and পরিমাণ for ফার্মেসি, মোবাইলের নাম for মোবাইল), then the তথ্য section.

**Consequences.**
- Layout only. Validation order and messages (BR-13), the summary, saving and sync are unchanged.
- Older HISAB360 builds keep the old order until they update.
