document.addEventListener('DOMContentLoaded', () => {
  // Dynamic copyright year
  const yearEl = document.getElementById('year');
  if (yearEl) {
    yearEl.textContent = new Date().getFullYear();
  }

  // Sticky header shadow on scroll
  const header = document.getElementById('header');
  if (header) {
    window.addEventListener('scroll', () => {
      header.classList.toggle('scrolled', window.scrollY > 12);
    });
  }

  // Mobile menu toggle
  const mobileToggle = document.getElementById('mobileToggle');
  const mobileMenu = document.getElementById('mobileMenu');
  if (mobileToggle && mobileMenu) {
    mobileToggle.addEventListener('click', () => {
      const isOpen = mobileMenu.classList.toggle('open');
      mobileToggle.setAttribute('aria-expanded', String(isOpen));
    });

    mobileMenu.querySelectorAll('a').forEach((link) => {
      link.addEventListener('click', () => {
        mobileMenu.classList.remove('open');
        mobileToggle.setAttribute('aria-expanded', 'false');
      });
    });
  }

  // Product category filter
  const filterBtns = document.querySelectorAll('.filter-btn');
  const productCards = document.querySelectorAll('.product-card');

  filterBtns.forEach((btn) => {
    btn.addEventListener('click', () => {
      filterBtns.forEach((b) => {
        b.classList.remove('active');
        b.setAttribute('aria-selected', 'false');
      });
      btn.classList.add('active');
      btn.setAttribute('aria-selected', 'true');

      const filter = btn.dataset.filter;
      productCards.forEach((card) => {
        const show = filter === 'all' || card.dataset.category === filter;
        card.classList.toggle('hidden', !show);
      });
    });
  });

  // Monthly subscription budget estimator
  const calcMilkType = document.getElementById('calcMilkType');
  const calcQty = document.getElementById('calcQty');
  const calcFreq = document.getElementById('calcFreq');
  const estTotal = document.getElementById('estTotal');
  const estBreakdown = document.getElementById('estBreakdown');

  function updateEstimator() {
    if (!calcMilkType || !calcQty || !calcFreq || !estTotal || !estBreakdown) return;

    const pricePerLitre = parseFloat(calcMilkType.value);
    const qty = parseFloat(calcQty.value);
    const deliveries = parseInt(calcFreq.value, 10);
    const total = Math.round(pricePerLitre * qty * deliveries);

    estTotal.textContent = `₹ ${total.toLocaleString('en-IN')}`;
    estBreakdown.textContent = `${qty} L × ${deliveries} deliveries`;
  }

  if (calcMilkType && calcQty && calcFreq) {
    [calcMilkType, calcQty, calcFreq].forEach((el) => {
      el.addEventListener('change', updateEstimator);
    });
    updateEstimator();
  }
});
