// Shared JavaScript for the Personal Expense Tracker website.
const STORAGE_KEY = "expenseTrackerTransactions";

function getTransactions() {
  const saved = localStorage.getItem(STORAGE_KEY);
  return saved ? JSON.parse(saved) : [];
}

function saveTransactions(items) {
  localStorage.setItem(STORAGE_KEY, JSON.stringify(items));
}

function money(value) {
  return "₹" + Number(value).toLocaleString("en-IN", {
    minimumFractionDigits: 2, maximumFractionDigits: 2
  });
}

function safeText(value) {
  return String(value).replace(/[&<>"']/g, function (char) {
    return {"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#039;"}[char];
  });
}

function updateAccountLink() {
  const link = document.getElementById("accountLink");
  if (link && localStorage.getItem("expenseTrackerUser")) {
    link.textContent = "Sign Out";
    link.href = "#";
    link.addEventListener("click", function (event) {
      event.preventDefault();
      localStorage.removeItem("expenseTrackerUser");
      window.location.href = "signin.html";
    });
  }
}

function showDashboard() {
  const incomeBox = document.getElementById("totalIncome");
  if (!incomeBox) return;
  const items = getTransactions();
  const income = items.filter(x => x.type === "Income").reduce((sum, x) => sum + Number(x.amount), 0);
  const expenses = items.filter(x => x.type === "Expense").reduce((sum, x) => sum + Number(x.amount), 0);
  document.getElementById("totalIncome").textContent = money(income);
  document.getElementById("totalExpenses").textContent = money(expenses);
  document.getElementById("netBalance").textContent = money(income - expenses);

  const recent = [...items].sort((a,b) => b.date.localeCompare(a.date)).slice(0,5);
  const recentBody = document.getElementById("recentTransactions");
  recentBody.innerHTML = "";
  document.getElementById("recentEmpty").hidden = recent.length > 0;
  recent.forEach(item => {
    const row = document.createElement("tr");
    const sign = item.type === "Income" ? "+" : "−";
    const cls = item.type === "Income" ? "amount-income" : "amount-expense";
    row.innerHTML = `<td>${safeText(item.description)}</td><td>${safeText(item.category)}</td><td>${safeText(item.date)}</td><td class="${cls}">${sign}${money(item.amount)}</td>`;
    recentBody.appendChild(row);
  });

  const categoryTotals = {};
  items.filter(x => x.type === "Expense").forEach(x => {
    categoryTotals[x.category] = (categoryTotals[x.category] || 0) + Number(x.amount);
  });
  const topCategories = Object.entries(categoryTotals).sort((a,b) => b[1] - a[1]).slice(0,5);
  const categoryBox = document.getElementById("categorySummary");
  categoryBox.innerHTML = "";
  document.getElementById("categoryEmpty").hidden = topCategories.length > 0;
  topCategories.forEach(([category, amount]) => {
    const percent = expenses ? (amount / expenses) * 100 : 0;
    const row = document.createElement("div");
    row.className = "category-row";
    row.innerHTML = `<div class="category-label"><span>${safeText(category)}</span><strong>${money(amount)}</strong></div><div class="progress"><span style="width:${percent}%"></span></div>`;
    categoryBox.appendChild(row);
  });
}

function showTransactions() {
  const body = document.getElementById("allTransactions");
  if (!body) return;
  const filter = document.getElementById("filterType");
  function render() {
    const selected = filter.value;
    const items = getTransactions().filter(x => selected === "All" || x.type === selected).sort((a,b) => b.date.localeCompare(a.date));
    body.innerHTML = "";
    document.getElementById("allEmpty").hidden = items.length > 0;
    items.forEach(item => {
      const row = document.createElement("tr");
      const sign = item.type === "Income" ? "+" : "−";
      const cls = item.type === "Income" ? "amount-income" : "amount-expense";
      row.innerHTML = `<td>${safeText(item.description)}</td><td>${safeText(item.category)}</td><td>${safeText(item.date)}</td><td><span class="type-pill ${item.type.toLowerCase()}">${item.type}</span></td><td class="${cls}">${sign}${money(item.amount)}</td><td><button class="delete-button" data-id="${item.id}">Delete</button></td>`;
      body.appendChild(row);
    });
  }
  filter.addEventListener("change", render);
  body.addEventListener("click", function(event) {
    if (event.target.classList.contains("delete-button")) {
      const id = event.target.dataset.id;
      saveTransactions(getTransactions().filter(x => String(x.id) !== String(id)));
      render();
    }
  });
  render();
}

function setupTransactionForm() {
  const form = document.getElementById("transactionForm");
  if (!form) return;
  const dateBox = document.getElementById("date");
  dateBox.value = new Date().toISOString().slice(0,10);
  form.addEventListener("submit", function(event) {
    event.preventDefault();
    const amount = Number(document.getElementById("amount").value);
    const message = document.getElementById("formMessage");
    if (!Number.isFinite(amount) || amount <= 0) {
      message.textContent = "Enter an amount greater than zero.";
      return;
    }
    const item = {
      id: Date.now(), description: document.getElementById("description").value.trim(),
      amount: amount, type: document.getElementById("type").value,
      category: document.getElementById("category").value, date: dateBox.value,
      payment: document.getElementById("payment").value
    };
    if (!item.description || !item.date) {
      message.textContent = "Please complete all required fields.";
      return;
    }
    const items = getTransactions();
    items.push(item);
    saveTransactions(items);
    message.textContent = "Transaction saved successfully.";
    form.reset();
    dateBox.value = new Date().toISOString().slice(0,10);
    showTransactions();
  });
}

function setupSignIn() {
  const form = document.getElementById("signinForm");
  if (!form) return;
  form.addEventListener("submit", function(event) {
    event.preventDefault();
    const email = document.getElementById("email").value.trim();
    const password = document.getElementById("password").value;
    const message = document.getElementById("signinMessage");
    if (!email.includes("@") || password.length < 4) {
      message.textContent = "Enter a valid email and a password of at least 4 characters.";
      return;
    }
    // Demo only: this is not secure user authentication.
    localStorage.setItem("expenseTrackerUser", email);
    message.textContent = "Demo sign-in successful. Opening dashboard...";
    setTimeout(() => window.location.href = "index.html", 700);
  });
}

document.addEventListener("DOMContentLoaded", function() {
  updateAccountLink();
  showDashboard();
  showTransactions();
  setupTransactionForm();
  setupSignIn();
});
