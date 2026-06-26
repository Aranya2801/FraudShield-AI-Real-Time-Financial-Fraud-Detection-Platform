# Contributing to FraudShield AI

Thank you for your interest in contributing to FraudShield AI! This document provides guidelines for contributing to this research-grade, production-quality fraud detection platform.

## Table of Contents

- [Code of Conduct](#code-of-conduct)
- [Types of Contributions](#types-of-contributions)
- [Development Setup](#development-setup)
- [Branch Strategy](#branch-strategy)
- [Coding Standards](#coding-standards)
- [Testing Requirements](#testing-requirements)
- [ML Contribution Guidelines](#ml-contribution-guidelines)
- [Documentation](#documentation)
- [Submitting PRs](#submitting-prs)
- [Research Contributions](#research-contributions)

---

## Code of Conduct

This project follows a professional code of conduct:
- Be respectful and constructive in all interactions
- Focus on technical merit in code reviews
- Welcome contributions from all backgrounds
- Prioritize security and accuracy in fraud detection

---

## Types of Contributions

### 🧠 ML/Research
- New fraud detection models or architectures
- Improved feature engineering techniques
- Novel graph analysis methods
- Benchmark comparisons
- Research paper implementations

### 🔧 Engineering
- Performance improvements
- API enhancements
- New streaming pipeline components
- Infrastructure improvements
- Security hardening

### 📊 Data & Datasets
- New synthetic data patterns
- Dataset preprocessing scripts
- Data quality improvements
- New fraud pattern simulations

### 📖 Documentation
- Architecture documentation
- API documentation
- Tutorial notebooks
- Deployment guides

### 🐛 Bug Fixes
- Bug reports and fixes
- Edge case handling
- Test coverage improvements

---

## Development Setup

```bash
# 1. Fork and clone
git clone https://github.com/YOUR_USERNAME/fraud-detection-platform.git
cd fraud-detection-platform

# 2. Set up environment
make setup

# 3. Create feature branch
git checkout -b feature/your-feature-name

# 4. Make changes and test
make test
make lint

# 5. Commit with conventional commits
git commit -m "feat(ml): add temporal attention to GNN layers"

# 6. Push and create PR
git push origin feature/your-feature-name
```

---

## Branch Strategy

| Branch | Purpose | Protection |
|---|---|---|
| `main` | Production-ready code | Protected, requires 2 reviews |
| `develop` | Integration branch | Protected, requires 1 review |
| `feature/*` | New features | Open |
| `fix/*` | Bug fixes | Open |
| `research/*` | Experimental ML | Open |
| `release/*` | Release preparation | Protected |

---

## Coding Standards

### Python

```python
# ✅ Good: Type hints, docstrings, structlog
async def score_transaction(
    self, 
    transaction: TransactionRequest,
) -> DetectionResult:
    """
    Score a single transaction using the AdaptiveEnsemble.
    
    Args:
        transaction: Validated transaction request
        
    Returns:
        DetectionResult with fraud score and risk breakdown
        
    Raises:
        DetectionPipelineError: If inference pipeline fails
    """
    logger.info("Scoring transaction", txn_id=transaction.transaction_id)
    ...

# ❌ Bad: No types, no docs
def score(txn):
    ...
```

**Style guide:**
- Python 3.11+ with full type hints
- Black formatter (line length 100)
- isort for imports
- structlog for all logging (never `print()`)
- Async/await for I/O operations
- Pydantic v2 for data validation

### TypeScript/React

```typescript
// ✅ Good: Typed props, JSDoc, motion animations
interface AlertCardProps {
  alert: FraudAlert;
  onDismiss: (id: string) => void;
  className?: string;
}

/**
 * Displays a real-time fraud alert with risk level badge and action buttons.
 */
export function AlertCard({ alert, onDismiss, className }: AlertCardProps) {
  return (
    <motion.div
      initial={{ opacity: 0, y: -10 }}
      animate={{ opacity: 1, y: 0 }}
      className={cn("rounded-xl border border-white/10 p-4", className)}
    >
      ...
    </motion.div>
  );
}
```

---

## Testing Requirements

All PRs must maintain **≥ 80% test coverage** and include:

### For ML contributions:
```python
# Required tests for new models:
def test_model_output_shape():
    """Output shape must match expected dimensions."""
    
def test_model_probabilities_sum_to_one():
    """Probability outputs must be valid distributions."""
    
def test_model_handles_edge_cases():
    """NaN inputs, zero values, extreme values."""
    
def test_model_inference_latency():
    """Single inference must complete in < 50ms."""

def test_model_calibration():
    """Predicted probabilities must be calibrated (Brier score < 0.1)."""
```

### For API contributions:
```python
# Required tests for new endpoints:
def test_endpoint_requires_auth():
def test_valid_request_returns_200():
def test_response_matches_schema():
def test_invalid_input_returns_422():
def test_endpoint_rate_limiting():
```

---

## ML Contribution Guidelines

### Adding a New Model

1. **Create model file**: `src/ml/models/your_model.py`
2. **Implement interface**:
   ```python
   class YourModel(nn.Module):
       def forward(self, x: Tensor) -> Dict[str, Tensor]: ...
       def anomaly_score(self, x: Tensor) -> Tensor: ...
   ```
3. **Add to ensemble**: Register in `AdaptiveEnsemblePredictor`
4. **Write training script**: `src/ml/training/train_your_model.py`
5. **Add tests**: `tests/unit/ml/test_your_model.py`
6. **Benchmark**: Report AUC-ROC, F1, latency on IEEE-CIS test set
7. **Document**: Add entry to `docs/Architecture.md`

### Benchmark Requirements

New models must report on the **IEEE-CIS Fraud Detection dataset**:

| Metric | Minimum |
|---|---|
| AUC-ROC | ≥ 0.95 |
| Average Precision | ≥ 0.85 |
| F1 Score | ≥ 0.85 |
| Inference Latency | ≤ 50ms (p99) |

### Research Paper Implementations

If implementing a paper:
1. Link to the paper in the docstring
2. Note any deviations from the original
3. Include reproduction of key results in `notebooks/research/`
4. Add citation to `CITATIONS.md`

---

## Documentation

All public functions/classes must have:
- **Docstring** (Google style)
- **Type hints** (all parameters and return types)
- **Example** in docstring for complex functions

New features must include:
- Entry in `docs/` directory
- Updated `README.md` if user-facing
- Jupyter notebook example in `notebooks/`

---

## Submitting PRs

### PR Checklist

```markdown
## Changes
- [ ] Clear description of what changed and why

## Type
- [ ] Bug fix
- [ ] New feature
- [ ] Performance improvement
- [ ] Documentation

## Testing
- [ ] Unit tests added/updated
- [ ] Integration tests pass
- [ ] Coverage ≥ 80%
- [ ] No regression in benchmark metrics

## ML-specific (if applicable)
- [ ] Benchmark results included
- [ ] Model evaluated on IEEE-CIS test set
- [ ] Latency benchmark included

## Code Quality
- [ ] `make lint` passes
- [ ] `make format-check` passes
- [ ] `make type-check` passes
- [ ] `make security-scan` passes

## Documentation
- [ ] Docstrings updated
- [ ] README updated (if needed)
- [ ] Architecture docs updated (if needed)
```

### Commit Convention

Use [Conventional Commits](https://conventionalcommits.org):

```
feat(ml): add transformer-based feature encoder
fix(api): handle None device_id in detection endpoint
perf(inference): vectorize batch prediction for 3x speedup
docs(architecture): add streaming pipeline diagram
test(ml): add GNN calibration tests
chore(deps): upgrade torch to 2.1.2
```

---

## Research Contributions

We especially welcome research contributions. If you have:
- A novel fraud detection approach
- Improved graph neural network architecture
- Better anomaly detection method
- Privacy-preserving detection technique

Please open a **Research Discussion** issue first to align on:
- Research question and hypothesis
- Evaluation methodology
- Datasets to use
- Expected contribution to the project

---

## Questions?

- Open a [Discussion](https://github.com/yourusername/fraud-detection-platform/discussions)
- Tag issues with `question` label
- For security issues, see [SECURITY.md](SECURITY.md)

Thank you for making financial fraud detection better for everyone! 🛡️
