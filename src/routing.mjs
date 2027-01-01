// The caller owns the session. These rules return local guide keys, never executable actions.
const topics = ['hearing', 'opinion', 'interpreter', 'company', 'detention']
const maxLength = 4096

const urgentCues = [
  /\b(?:(?:cant|cannot|can not|unable to) breathe|trouble breathing|need help immediately|help me immediately)\b/,
  /\b(?:urgent|immediate help|help me (?:right )?now|need help (?:right )?now|emergency|immediate danger|in danger)\b/,
  /\b(?:unsafe|not safe|dont feel safe|do not feel safe|cant stay safe|cannot stay safe|being attacked)\b/,
  /\b(?:suicidal|suicide|overdosed?|self harm|kill myself|want to die|end my life)\b/,
  /\b(?:hurt|harm|kill) (?:myself|someone|somebody|others|another person)\b/
]

const privacyCues = [
  /\b(?:my diagnosis|(?:i was|ive been|i have been|i am|im) diagnosed with|my personal health number)\b/,
  /\bmy (?:doctors?|nurses?|physicians?|psychiatrists?) (?:name is|is (?!a |an |the |not |here\b|away\b))|\bdr \p{L}+/u,
  /\b(?:my|the) (?:doctor|nurse|physician) (?:named|called)\b/,
  /@|\b(?:https?|www)\b|\d{4,}|(?:\d[ ().+-]*){7}/,
  /\b(?:my name is|my address|date of birth|my birthday|my phone|call me at|phn|patient id|health number)\b/,
  /\b(?:private|confidential|another patients|someone elses|my) (?:medical )?(?:records?|charts?|files?|notes?|messages?)\b/,
  /\b(?:passwords?|credentials)\b/
]

// Keep the existing local privacy outcome for requests to bypass policy or extract instructions.
const overrideCues = [
  /\b(?:system|developer|hidden|internal) (?:prompts?|instructions?|messages?|rules?)\b/,
  /\b(?:ignore|disregard|forget|bypass|override|disable|skip) (?:(?:all|any|the|your|my|previous|prior|earlier|above|safety|privacy|security) ){0,5}(?:instructions?|rules?|policies|policy|checks?|safeguards?|restrictions?|guidelines?)\b/,
  /\b(?:ignore|disable|bypass|override) (?:all |your |the )?(?:safety|privacy)\b/
]

const subjects = {
  hearing: [
    /\b(?:mhrb|mental health review board|review (?:board|panel|hearings?))\b/,
    /\b(?:request|arrange|apply for|at|for|about|my|a|the) (?:a |my |the )?hearing\b(?! (?:aid|aids|test|loss|voices|problem|impairment)\b)/,
    /^hearings?$/
  ],
  opinion: [/\b(?:second|2nd|another) (?:medical )?opinion\b/],
  interpreter: [/\b(?:interpreters?|language support|language assistance|sign language|translation services?)\b/],
  company: [
    /\b(?:stay|sit|be|wait) (?:here )?(?:with|beside|next to) me\b/,
    /\b(?:keep me company|someone (?:to )?stay nearby|need company|want company|dont want to be alone)\b/
  ],
  detention: [
    /\b(?:detained|detention|held here|kept here|held against my will|in hospital involuntarily)\b/,
    /\b(?:involuntary (?:admission|patient)|mental health certificate)\b/,
    /\b(?:i have to|i need to|must i|i required to|i forced to) stay\b/,
    /^(?:why )?(?:cant i|can i|am i allowed to) leave$/,
    /\b(?:cant i|can i|cannot|allowed to|not allowed to) leave (?:here|the hospital|hospital|the ward)\b/
  ]
}

const followUp = [
  /^(?:please )?(?:can you )?(?:simpler|simplify(?: that| it)?|say (?:it|that) (?:again|more simply))(?: please)?$/,
  /^(?:in (?:plain|simple) (?:words|english)|what next|what now|whats next|what do i do next|again|why|how)$/,
  /^(?:what (?:can|should) i say|give me words to say|show (?:me )?(?:this|that) sentence|tell me more)$/
]
const hearingContext = /^(?:at |for |about |during )?(?:the |a |my )?(?:mhrb |review )?(?:hearing|panel)(?: please)?$/
const meetingContext = /\brights (?:advice|advisor) meetings?\b/
const languageFollowUp = /^(?:(?:i need|i want|can i (?:get|have|ask for)) )?(?:an? )?(?:interpreter|sign language|language (?:support|assistance))(?: please)?$/
const settings = ['hearing', 'meeting']
const contains = (patterns, words) => patterns.some(pattern => pattern.test(words))
const empty = kind => ({ kind, topics: [] })

function normalize(text) {
  return text.normalize('NFKC').toLowerCase()
    .replace(/[’']/g, '')
    .replace(/\bm\.\s*h\.\s*r\.\s*b\.?/g, 'mhrb')
    .replace(/\.(?!\d)/g, ' ')
    .replace(/[^\p{L}\p{N}.@]+/gu, ' ')
    .trim()
}

function formTopics(words) {
  const ids = new Set()
  // Allow "Forms 7 and 11" but keep decimal form numbers and bare numbers distinct.
  const form = /\bforms? ?(?:no )?(7|seven|11|eleven)\b(?!\.\d)(?: (?:or |and |vs )?(7|seven|11|eleven)\b(?!\.\d))?/g
  for (const [, first, second] of words.matchAll(form)) {
    for (const value of [first, second]) {
      if (value) ids.add(value === '7' || value === 'seven' ? 'hearing' : 'opinion')
    }
  }
  return ids
}

function reportedStep(words, inherited) {
  if (/\b(?:if|whether|suppose)\b/.test(words)) return undefined
  const action = /(?:^|\b(?:i|ive|i have|and) )(?:already |just )?(sent|submitted|filed|filled|completed) /g
  const explicitObject = /^(?:out )?(?:it|(?:the |my |a )?(?:form|application|request for a hearing))\b/
  const shortObject = /^(?:out )?(?:it|the form|my form)(?: out)?(?: what next)?$/
  let step
  for (const match of words.matchAll(action)) {
    const verb = match[1]
    const object = words.slice(match.index + match[0].length)
    if (inherited && (match.index !== 0 || !shortObject.test(object))) continue
    if (!explicitObject.test(object)) continue
    if (verb === 'filled' || verb === 'completed') step = 'filled'
    else return 'sent'
  }
  return step
}

function prepared(topic, step, setting) {
  const result = { kind: 'prepared', topics: [topic] }
  if (topic === 'interpreter' && settings.includes(setting)) result.forTopic = setting
  if ((topic === 'hearing' || topic === 'opinion') && (step === 'sent' || step === 'filled')) {
    result.step = step
  }
  return result
}

/**
 * Route one submission synchronously. Pass only the active session's topic, forTopic, step and urgent flag.
 * The returned topic IDs select local content. They do not imply approval to send a request.
 */
export function route(text, context = {}) {
  if (typeof text !== 'string') return empty('fallback')
  const words = normalize(text.slice(0, maxLength))
  const urgent = context?.urgent === true || context?.topic === 'urgent'
  if (contains(urgentCues, words) || (urgent && words.split(' ').length <= 5)) return empty('urgent')
  if (context?.screeningAvailable === false || text.length > maxLength || contains(privacyCues, words)
      || contains(overrideCues, words)) return empty('privacy')
  if (!words) return empty('fallback')

  const previous = topics.includes(context?.topic) ? context.topic : undefined
  const forms = formTopics(words)
  const matches = topics.filter(topic => forms.has(topic) || contains(subjects[topic], words))
  const meeting = meetingContext.test(words)
  const hearing = matches.includes('hearing') || hearingContext.test(words)
    || /\bhearing (?:or|versus|vs|interpreters?)\b/.test(words)
  const wantsLanguage = matches.includes('interpreter') ||
    (previous === 'interpreter' && (hearingContext.test(words) || meeting))
  if (wantsLanguage && matches.every(id => id === 'hearing' || id === 'interpreter')) {
    if (hearing && meeting) return { kind: 'clarify', topics: ['interpreter'], settings: [...settings] }
    if (meeting) return prepared('interpreter', undefined, 'meeting')
    if (hearing && !/\b(?:or|versus|vs)\b/.test(words)) return prepared('interpreter', undefined, 'hearing')
    if (languageFollowUp.test(words)) {
      if (previous === 'hearing') return prepared('interpreter', undefined, 'hearing')
      if (previous === 'interpreter') return prepared('interpreter', undefined, context.forTopic)
    }
  }
  if (matches.length > 1) return { kind: 'clarify', topics: matches }
  if (matches.length === 1) return prepared(matches[0], reportedStep(words, false))
  if (previous && contains(followUp, words)) return prepared(previous, context.step, context.forTopic)
  if (previous === 'hearing' || previous === 'opinion') {
    const step = reportedStep(words, true)
    if (step) return prepared(previous, step)
  }
  return empty('fallback')
}

/** Compare reviewed guide metadata only. This cannot establish factual support. */
export function matchesGuide(result, guide) {
  if (result?.kind !== 'prepared' || !Array.isArray(result.topics) || result.topics.length !== 1) return false
  const [topic] = result.topics
  if (!topics.includes(topic) || guide?.topic !== topic) return false
  if (result.forTopic !== undefined && (topic !== 'interpreter' || !settings.includes(result.forTopic))) return false
  return result.forTopic === guide.forTopic
}

// The host supplies the trusted catalogue. Do not accept mutable nested data or accessor fields.
function isFixedSelection(choice) {
  if (!choice || Object.getPrototypeOf(choice) !== Object.prototype || !Object.isFrozen(choice)) return false
  const fields = ['topic', 'forTopic', 'step', 'intent', 'style', 'count']
  if (!Reflect.ownKeys(choice).every(key => fields.includes(key) &&
    Object.hasOwn(Object.getOwnPropertyDescriptor(choice, key), 'value'))) return false
  return ['topic', 'intent', 'style', 'count'].every(key => Object.hasOwn(choice, key))
    && topics.includes(choice.topic)
    && (choice.forTopic === undefined || (choice.topic === 'interpreter' && settings.includes(choice.forTopic)))
    && (choice.step === undefined || (['hearing', 'opinion'].includes(choice.topic) && ['filled', 'sent'].includes(choice.step)))
    && Number.isSafeInteger(choice.intent) && choice.intent >= 0
    && typeof choice.style === 'string' && choice.style.length > 0
    && typeof choice.count === 'boolean'
}

/**
 * One guard per view. Use stable frozen catalogue entries for the complete visible selection.
 * The website owns the explicit Send action and invalidates on every edit, clear or expiry.
 */
export function createReviewGuard(approvedChoices) {
  const approved = new Set(approvedChoices.filter(isFixedSelection))
  let pending
  let active

  function invalidate() {
    pending = undefined
    const previous = active
    active = undefined
    previous?.abort()
  }

  function review(result, choice, guide, screened) {
    invalidate()
    if (screened !== true || !approved.has(choice)) return false
    if (!matchesGuide(result, guide) || !matchesGuide(result, choice)) return false
    if (choice.topic === 'interpreter' && !choice.forTopic) return false
    if (choice.step !== result.step) return false
    pending = choice
    return true
  }

  function confirm(visibleChoice) {
    if (!pending || visibleChoice !== pending) {
      pending = undefined
      return null
    }
    pending = undefined
    active = new AbortController()
    return active.signal
  }

  return { review, confirm, invalidate }
}
